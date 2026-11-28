'use strict';

// Recorrido 3: Hospital Shriners México. Requisitos propios, paquete por coordenadas y aceptación.

const db = require('../../src/models');
const cola = require('../../src/core/cola');
const eventos = require('../../src/core/eventos');
const { limpiarBase } = require('../helpers/db');
const { COMPLETAS } = require('../../src/modules/solicitudes/__tests__/ayudantes');
const { plantillasDePrueba } = require('../../src/modules/paquetes/__tests__/ayudantes');
const e = require('./ayudantes');

jest.setTimeout(90_000);

beforeEach(async () => {
  await limpiarBase();
  cola.vaciar();
});
afterEach(() => eventos.esperarEventos());

const estado = async (id) => (await db.Solicitud.findByPk(id)).estado;

test('evaluación MEXICO → requisitos de México sin los internacionales → coordenadas → aceptada', async () => {
  const familia = await e.registrarFamilia();
  const coordinador = await e.personal('coordinador');
  const { mexico } = await plantillasDePrueba();
  const { id } = await e.hastaEvaluacion(familia, coordinador, COMPLETAS);

  await coordinador.api.post(`/solicitudes/${id}/evaluaciones`, e.EVALUACION('MEXICO'), {
    esperado: 201,
  });
  expect(await estado(id)).toBe('PAQUETE_EXTERIOR');
  expect((await db.Solicitud.findByPk(id)).paquete).toBe('MEXICO');

  // Solo los requisitos de México (y los de la evaluación, ya cumplidos).
  const { body: lista } = await familia.api.get(`/solicitudes/${id}/documentos`, 200);
  expect(lista.rutas).toEqual(['EVALUACION', 'MEXICO']);
  expect(lista.requisitos.filter((r) => r.ruta === 'INTERNACIONAL')).toEqual([]);
  const pendientes = await e.pendientesDeCaptura(familia.api, id);
  expect(pendientes.map((r) => r.tipoDocumento.codigo).sort()).toEqual([
    'consentimiento_ortopedico',
    'informacion_financiera',
    'inmunizaciones',
    'registro_domicilio_croquis',
    'seguros',
  ]);
  // Un documento del paquete internacional no se puede capturar en este caso.
  const ajeno = await familia.api.post(
    `/solicitudes/${id}/documentos`,
    { tipoDocumentoId: await e.idTipo('consentimiento_divulgacion_firmado') },
    { esperado: 409 },
  );
  expect(ajeno.body.codigo).toBe('DOCUMENTO_NO_REQUERIDO');

  await e.capturarPendientes(familia.api, id);
  for (const tipo of ['divulgacion_informacion_medica', 'telesalud', 'condiciones_atencion']) {
    const decision = await e.decidirConsentimiento(familia.api, id, tipo, 'acepta');
    // La respuesta ya no pide una hoja firmada que México no usa.
    expect(decision.body).toMatchObject({
      decision: 'acepta',
      estadoFirma: 'no_aplica',
      firmaPendiente: false,
    });
  }
  await e.decidirConsentimiento(familia.api, id, 'marketing', 'no_acepta');
  // La familia no ve firmas pendientes que no podría resolver en este paquete.
  const resumen = await familia.api.get(`/solicitudes/${id}`, 200);
  expect(
    resumen.body.consentimientos.map((c) => [c.tipo, c.estadoFirma, c.firmaPendiente]),
  ).toEqual([
    ['divulgacion_informacion_medica', 'no_aplica', false],
    ['marketing', 'no_aplica', false],
    ['telesalud', 'no_aplica', false],
    ['condiciones_atencion', 'no_aplica', false],
  ]);
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  await e.validarCapturados(coordinador.api, id);
  // Los consentimientos aceptados no piden las hojas del paquete internacional.
  const validacion = await coordinador.api.get(`/solicitudes/${id}/validacion`, 200);
  expect(validacion.body.listoParaConfirmar).toBe(true);
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  expect(await estado(id)).toBe('COMPLETA');

  // Paquete final por coordenadas con la plantilla de México.
  const final = await e.generarPaquete(coordinador.api, id, 'final');
  expect(final).toMatchObject({ paquete: 'MEXICO', tipo: 'final' });
  expect(final.plantillas.map((x) => x.codigo)).toEqual([mexico.codigo]);
  await coordinador.api.post(
    `/paquetes/${final.id}/enlace`,
    { confirmoRevision: true },
    {
      esperado: 200,
    },
  );
  await coordinador.api.post(
    `/solicitudes/${id}/envios`,
    { paqueteId: final.id, destino: 'MEXICO', fecha: e.hoyLocal(), metodo: 'mensajeria' },
    { esperado: 201 },
  );
  await coordinador.api.post(
    `/solicitudes/${id}/respuestas`,
    { fecha: e.hoyLocal(), resultado: 'aceptada' },
    { esperado: 201 },
  );
  await e.procesarCola();
  expect(await estado(id)).toBe('ACEPTADA');

  expect(await e.historial(id)).toEqual([
    'BORRADOR',
    'CAPTURA',
    'EN_REVISION',
    'EN_EVALUACION',
    'PAQUETE_EXTERIOR',
    'EN_REVISION',
    'COMPLETA',
    'ENVIADA',
    'ACEPTADA',
  ]);
  const notificaciones = await e.tiposNotificados(familia.usuario.id);
  expect(notificaciones.at(-1)).toBe('RESPUESTA_REGISTRADA');
  expect(await e.acciones(id)).toEqual(
    expect.arrayContaining([
      'solicitud.decidir_ruta_exterior',
      'envio.registrar',
      'solicitud.respuesta_aceptada',
    ]),
  );
  const seguimiento = await familia.api.get(`/solicitudes/${id}/seguimiento`, 200);
  expect(seguimiento.body.ruta).toBe('EXTERIOR');
  expect(seguimiento.body.pasos.map((x) => x.codigo)).toEqual([
    'SOLICITUD_CREADA',
    'CAPTURA',
    'EN_REVISION',
    'EVALUACION_RUTA',
    'PAQUETE_EXTERIOR',
    'COMPLETA',
    'ENVIADA',
    'RESPUESTA',
  ]);
  expect(seguimiento.body.pasos.at(-1)).toMatchObject({
    estado: 'completado',
    resultado: 'ACEPTADA',
  });

  // La respuesta llega a la familia como un aviso neutral: no anuncia la aceptación clínica.
  const aviso = await db.Notificacion.findOne({
    where: { usuarioId: familia.usuario.id, tipo: 'RESPUESTA_REGISTRADA' },
  });
  expect(`${aviso.titulo} ${aviso.cuerpo}`).not.toMatch(/acept|aprob|admitid/i);
});
