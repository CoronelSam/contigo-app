'use strict';

// Recorrido 2: programa internacional con el formulario llenado en la app, de punta a punta.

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

test('secciones con conflicto → consentimientos → corrección → internacional → paquete → Shriners → Honduras', async () => {
  const familia = await e.registrarFamilia();
  const coordinador = await e.personal('coordinador');
  const administrador = await e.personal('administrador');
  await plantillasDePrueba();

  const nino = await e.ninoConResponsable(familia);
  const { body: creada } = await familia.api.post(
    '/solicitudes',
    { pacienteId: nino.id },
    { esperado: 201 },
  );
  const id = creada.id;
  await familia.api.put(`/solicitudes/${id}/modalidad`, { modalidad: 'app' }, { esperado: 200 });

  // Borrador de la sección y conflicto de versión entre dos dispositivos.
  const ruta = `/solicitudes/${id}/secciones/informacion_medica`;
  const borrador = await familia.api.put(
    ruta,
    { datos: { diagnostico: COMPLETAS.informacion_medica.diagnostico } },
    { esperado: 200 },
  );
  expect(borrador.body.estado).toBe('incompleta');
  const v1 = borrador.headers.etag;
  const otroDispositivo = await familia.api.put(
    ruta,
    { datos: COMPLETAS.informacion_medica },
    { ifMatch: v1, esperado: 200 },
  );
  expect(otroDispositivo.body.estado).toBe('completa');
  const conflicto = await familia.api.put(
    ruta,
    { datos: { diagnostico: 'Versión vieja del teléfono (ficticio)' } },
    { ifMatch: v1, esperado: 412 },
  );
  expect(conflicto.body.codigo).toBe('SECCION_VERSION_CONFLICTO');
  expect((await familia.api.get(ruta, 200)).body.datos.diagnostico).toBe(
    COMPLETAS.informacion_medica.diagnostico,
  );

  // Las demás secciones; crecimiento y movilidad queda a medias.
  for (const seccion of [
    'embarazo_nacimiento',
    'antecedentes_medicos',
    'medicamentos_alergias',
    'educacion',
  ]) {
    await e.guardarSeccion(familia.api, id, seccion, COMPLETAS[seccion]);
  }
  await e.guardarSeccion(familia.api, id, 'crecimiento_movilidad', { sentarse: 'logrado' });

  // Profesional de salud con la certificación, y documentos de la evaluación.
  const certificacion = await e.capturar(familia.api, id, 'certificacion_medica', { semilla: 3 });
  await e.capturar(familia.api, id, 'fotos_condicion', { semilla: 1 });
  await e.capturar(familia.api, id, 'radiografias_informes', { semilla: 2 });
  await familia.api.put(
    `/solicitudes/${id}/profesional-salud`,
    {
      nombre: 'Dra. Ficticia Recorrido',
      especialidad: 'ortopedia_pediatrica',
      telefono: '9999-1111',
      documentoCertificacionId: certificacion.id,
    },
    { esperado: 200 },
  );

  // Consentimientos: sin abrir el texto no se decide.
  const { body: textos } = await familia.api.get('/consentimientos/textos', 200);
  const marketing = textos.find((t) => t.tipo === 'marketing');
  const sinAbrir = await familia.api.put(
    `/solicitudes/${id}/consentimientos/marketing`,
    { decision: 'no_acepta', textoId: marketing.id },
    { esperado: 409 },
  );
  expect(sinAbrir.body.codigo).toEqual(expect.stringMatching(/NO_ABIERTO/));
  await e.decidirConsentimiento(familia.api, id, 'marketing', 'no_acepta');
  for (const tipo of ['divulgacion_informacion_medica', 'telesalud', 'condiciones_atencion']) {
    const decision = await e.decidirConsentimiento(familia.api, id, tipo, 'acepta');
    expect(decision.body).toMatchObject({ estadoFirma: 'pendiente', firmaPendiente: true });
  }

  // Envío con faltantes: queda en revisión con la sección señalada.
  const envio = await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  expect(envio.body.solicitud.estado).toBe('EN_REVISION');
  expect(envio.body.faltantes).toEqual(
    expect.arrayContaining([expect.objectContaining({ codigo: 'crecimiento_movilidad' })]),
  );

  // El coordinador pide la corrección de la sección.
  await coordinador.api.post(
    `/solicitudes/${id}/correcciones`,
    {
      seccion: 'crecimiento_movilidad',
      motivo: 'dato_incompleto',
      observaciones: 'Falta completar los hitos de movilidad (ficticio).',
    },
    { esperado: 201 },
  );
  expect(await estado(id)).toBe('INFO_ADICIONAL');
  await e.guardarSeccion(familia.api, id, 'crecimiento_movilidad', COMPLETAS.crecimiento_movilidad);
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  expect(await estado(id)).toBe('EN_REVISION');

  // Validación, confirmación y decisión INTERNACIONAL.
  await e.validarCapturados(coordinador.api, id);
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  expect(await estado(id)).toBe('EN_EVALUACION');
  await coordinador.api.post(`/solicitudes/${id}/evaluaciones`, e.EVALUACION('INTERNACIONAL'), {
    esperado: 201,
  });
  expect(await estado(id)).toBe('PAQUETE_EXTERIOR');

  // Documentos del paquete internacional: los formularios los cubren las secciones.
  const pendientes = await e.pendientesDeCaptura(familia.api, id);
  expect(pendientes.map((r) => r.tipoDocumento.codigo).sort()).toEqual([
    'consentimiento_condiciones_firmado',
    'consentimiento_divulgacion_firmado',
    'consentimiento_telesalud_firmado',
  ]);
  // En el paquete internacional, las firmas de lo aceptado quedan pendientes hasta las hojas.
  const antesDeFirmar = await familia.api.get(`/solicitudes/${id}`, 200);
  expect(
    antesDeFirmar.body.consentimientos.filter((c) => c.firmaPendiente).map((c) => c.tipo),
  ).toEqual(['divulgacion_informacion_medica', 'telesalud', 'condiciones_atencion']);
  const hojas = await e.capturarPendientes(familia.api, id);
  // Cada hoja firmada se vincula a su consentimiento.
  const consentimientoDe = {
    consentimiento_divulgacion_firmado: 'divulgacion_informacion_medica',
    consentimiento_telesalud_firmado: 'telesalud',
    consentimiento_condiciones_firmado: 'condiciones_atencion',
  };
  for (const hoja of hojas) {
    const tipo = consentimientoDe[hoja.tipoDocumento.codigo];
    await familia.api.put(
      `/solicitudes/${id}/consentimientos/${tipo}`,
      {
        decision: 'acepta',
        textoId: textos.find((t) => t.tipo === tipo).id,
        documentoFirmadoId: hoja.id,
      },
      { esperado: 200 },
    );
  }
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  await e.validarCapturados(coordinador.api, id);
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  expect(await estado(id)).toBe('COMPLETA');

  // Paquete borrador, final y enlace con la revisión confirmada.
  const borradorPdf = await e.generarPaquete(coordinador.api, id, 'borrador');
  expect(borradorPdf).toMatchObject({ tipo: 'borrador', paquete: 'INTERNACIONAL' });
  const final = await e.generarPaquete(coordinador.api, id, 'final');
  const sinRevision = await coordinador.api.post(
    `/paquetes/${final.id}/enlace`,
    { confirmoRevision: false },
    { esperado: 400 },
  );
  expect(sinRevision.body.campos).toEqual({ confirmoRevision: 'DEBE_CONFIRMAR' });
  const enlace = await coordinador.api.post(
    `/paquetes/${final.id}/enlace`,
    { confirmoRevision: true },
    { esperado: 200 },
  );
  expect(enlace.body.url).toEqual(expect.any(String));

  // Envío a Shriners y respuesta: información adicional.
  const enviarAShriners = (paquete) =>
    coordinador.api.post(
      `/solicitudes/${id}/envios`,
      { paqueteId: paquete.id, destino: 'INTERNACIONAL', fecha: e.hoyLocal(), metodo: 'correo' },
      { esperado: 201 },
    );
  await enviarAShriners(final);
  expect(await estado(id)).toBe('ENVIADA');
  await coordinador.api.post(
    `/solicitudes/${id}/respuestas`,
    {
      fecha: e.hoyLocal(),
      resultado: 'informacion_adicional',
      observaciones: 'Piden otra foto (ficticio)',
    },
    { esperado: 201 },
  );
  expect(await estado(id)).toBe('INFO_ADICIONAL');

  // Vuelta: la familia reenvía, el coordinador confirma y se envía otra vez.
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  expect(await estado(id)).toBe('COMPLETA');
  // El paquete anterior ya no vale para un envío nuevo: se genera y se revisa otro.
  const rechazado = await coordinador.api.post(
    `/solicitudes/${id}/envios`,
    { paqueteId: final.id, destino: 'INTERNACIONAL', fecha: e.hoyLocal(), metodo: 'correo' },
    { esperado: 409 },
  );
  expect(rechazado.body.codigo).toBe('ENVIO_SIN_PAQUETE_FINAL');
  const segundo = await e.generarPaquete(coordinador.api, id, 'final');
  await coordinador.api.post(
    `/paquetes/${segundo.id}/enlace`,
    { confirmoRevision: true },
    { esperado: 200 },
  );
  await enviarAShriners(segundo);
  await coordinador.api.post(
    `/solicitudes/${id}/respuestas`,
    { fecha: e.hoyLocal(), resultado: 'denegada' },
    { esperado: 201 },
  );
  expect(await estado(id)).toBe('DENEGADA');

  // Reapertura y atención en Honduras.
  await coordinador.api.post(
    `/solicitudes/${id}/reabrir-evaluacion`,
    { motivo: 'Shriners no aceptó el caso: buscar atención en Honduras (ficticio).' },
    { esperado: 200 },
  );
  expect(await estado(id)).toBe('EN_EVALUACION');
  await coordinador.api.post(`/solicitudes/${id}/evaluaciones`, e.EVALUACION('HONDURAS'), {
    esperado: 201,
  });
  const proveedor = await administrador.api.post(
    '/admin/proveedores-locales',
    {
      nombre: 'Hospital Ficticio del Recorrido',
      tipo: 'hospital_publico',
      departamentoCodigo: '08',
      especialidades: ['ortopedia_pediatrica'],
    },
    { esperado: 201 },
  );
  await coordinador.api.post(
    `/solicitudes/${id}/derivaciones-locales`,
    {
      proveedorId: proveedor.body.id,
      especialidad: 'ortopedia_pediatrica',
      fechaCita: e.enDias(5),
    },
    { esperado: 201 },
  );
  await e.procesarCola();
  expect(await estado(id)).toBe('DERIVADA_HN');

  expect(await e.historial(id)).toEqual([
    'BORRADOR',
    'CAPTURA',
    'EN_REVISION',
    'INFO_ADICIONAL',
    'EN_REVISION',
    'EN_EVALUACION',
    'PAQUETE_EXTERIOR',
    'EN_REVISION',
    'COMPLETA',
    'ENVIADA',
    'INFO_ADICIONAL',
    'EN_REVISION',
    'COMPLETA',
    'ENVIADA',
    'DENEGADA',
    'EN_EVALUACION',
    'DERIVADA_HN',
  ]);
  expect(await e.tiposNotificados(familia.usuario.id)).toEqual([
    'SOLICITUD_ENVIADA',
    'CORRECCION_SOLICITADA',
    'SOLICITUD_ENVIADA',
    'CAMBIO_ESTADO',
    'RUTA_DECIDIDA',
    'DOCUMENTOS_PENDIENTES',
    'SOLICITUD_ENVIADA',
    'CAMBIO_ESTADO',
    'CAMBIO_ESTADO',
    'RESPUESTA_REGISTRADA',
    'SOLICITUD_ENVIADA',
    'CAMBIO_ESTADO',
    'CAMBIO_ESTADO',
    'RESPUESTA_REGISTRADA',
    'CAMBIO_ESTADO',
    'RUTA_DECIDIDA',
    'CITA_PROGRAMADA',
  ]);
  expect(await e.acciones(id)).toEqual(
    expect.arrayContaining([
      'consentimientos.abrir_texto',
      'consentimientos.decidir',
      'correcciones.seccion',
      'solicitud.solicitar_correccion',
      'correcciones.resolver',
      'solicitud.decidir_ruta_exterior',
      'consentimientos.firma',
      'solicitud.confirmar_paquete',
      'paquete.solicitar',
      'paquete.revisar',
      'envio.registrar',
      'solicitud.respuesta_info_adicional',
      'solicitud.respuesta_denegada',
      'solicitud.reabrir_evaluacion',
      'derivaciones.crear',
    ]),
  );

  // La línea de tiempo muestra el camino vigente (Honduras) con la corrección como evento.
  const seguimiento = await familia.api.get(`/solicitudes/${id}/seguimiento`, 200);
  expect(seguimiento.body.pasos.map((x) => [x.codigo, x.estado])).toEqual([
    ['SOLICITUD_CREADA', 'completado'],
    ['CAPTURA', 'completado'],
    ['EN_REVISION', 'completado'],
    ['EVALUACION_RUTA', 'completado'],
    ['DERIVADA_HN', 'actual'],
    ['ATENDIDA_HN', 'pendiente'],
  ]);
  expect(seguimiento.body.pasos[2].eventos.map((x) => x.codigo)).toEqual(['INFO_ADICIONAL']);
  // El intento al exterior sigue visible: paquete, envíos con la información adicional y respuesta.
  expect(seguimiento.body.pasos[3].eventos.map((x) => x.codigo)).toEqual(['REAPERTURA']);
  expect(seguimiento.body.intentosAnteriores).toEqual([
    {
      ruta: 'EXTERIOR',
      pasos: [
        { codigo: 'PAQUETE_EXTERIOR', fecha: expect.any(String), eventos: [] },
        { codigo: 'COMPLETA', fecha: expect.any(String), eventos: [] },
        {
          codigo: 'ENVIADA',
          fecha: expect.any(String),
          eventos: [{ codigo: 'INFO_ADICIONAL', fecha: expect.any(String) }],
        },
        { codigo: 'RESPUESTA', fecha: expect.any(String), eventos: [], resultado: 'DENEGADA' },
      ],
    },
  ]);
});
