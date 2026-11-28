'use strict';

// Recorrido 1: ruta Honduras con fotos, de punta a punta por la API.

const db = require('../../src/models');
const cola = require('../../src/core/cola');
const eventos = require('../../src/core/eventos');
const { limpiarBase } = require('../helpers/db');
const { plantillaPara } = require('../../src/modules/ocr/__tests__/ayudantes');
const { COMPLETAS } = require('../../src/modules/solicitudes/__tests__/ayudantes');
const e = require('./ayudantes');

jest.setTimeout(60_000);

beforeEach(async () => {
  await limpiarBase();
  cola.vaciar();
});
afterEach(() => eventos.esperarEventos());

test('registro → fotos → OCR → revisión → validación → Honduras → no asistió → atendida', async () => {
  const familia = await e.registrarFamilia();
  const coordinador = await e.personal('coordinador');
  const voluntario = await e.personal('voluntario');
  const administrador = await e.personal('administrador');
  await plantillaPara('radiografias_informes');

  // Niño, responsable legal y solicitud por fotos.
  const nino = await e.ninoConResponsable(familia);
  const creada = await familia.api.post('/solicitudes', { pacienteId: nino.id }, { esperado: 201 });
  const id = creada.body.id;
  await familia.api.put(`/solicitudes/${id}/modalidad`, { modalidad: 'fotos' }, { esperado: 200 });

  // El coordinador asigna un voluntario para la jornada.
  await coordinador.api.post(
    `/solicitudes/${id}/asignaciones`,
    { voluntarioId: voluntario.usuario.id },
    { esperado: 201 },
  );

  // Captura de los documentos de la etapa de evaluación; las radiografías pasan por OCR.
  const fotos = await e.capturar(familia.api, id, 'fotos_condicion', { semilla: 1 });
  const radiografias = await e.capturar(familia.api, id, 'radiografias_informes', {
    paginas: 2,
    semilla: 2,
  });
  const certificacion = await e.capturar(familia.api, id, 'certificacion_medica', { semilla: 3 });
  await e.procesarCola();

  // Revisión del OCR por el voluntario asignado.
  const detalle = await voluntario.api.get(`/documentos/${radiografias.id}`, 200);
  const extraccionId = detalle.body.extraccion.id;
  const extraccion = await voluntario.api.get(`/extracciones/${extraccionId}`, 200);
  expect(extraccion.body.estado).toBe('por_confirmar');
  const diagnostico = extraccion.body.campos.find((c) => c.campo === 'diagnostico');
  await voluntario.api.patch(
    `/extracciones/${extraccionId}/campos/${diagnostico.id}`,
    { valor: 'Diagnóstico ficticio corregido por el voluntario' },
    { esperado: 200 },
  );
  // Los confiables se confirman en bloque; los dudosos, uno por uno.
  const campos = (await voluntario.api.get(`/extracciones/${extraccionId}`, 200)).body.campos;
  const pendientes = campos.filter((c) => c.estado === 'propuesto');
  const confiables = pendientes.filter((c) => !c.dudoso).map((c) => c.id);
  if (confiables.length) {
    await voluntario.api.post(
      `/extracciones/${extraccionId}/campos/confirmar`,
      { campoIds: confiables },
      { esperado: 200 },
    );
  }
  for (const campo of pendientes.filter((c) => c.dudoso)) {
    await voluntario.api.patch(
      `/extracciones/${extraccionId}/campos/${campo.id}`,
      { confirmar: true },
      { esperado: 200 },
    );
  }
  await voluntario.api.post(`/extracciones/${extraccionId}/confirmar`, {}, { esperado: 200 });
  const informacion = await voluntario.api.get(
    `/solicitudes/${id}/secciones/informacion_medica`,
    200,
  );
  expect(informacion.body.datos.diagnostico).toBe(
    'Diagnóstico ficticio corregido por el voluntario',
  );

  // El voluntario completa en la jornada lo que el OCR no cubre.
  await voluntario.api.put(
    `/solicitudes/${id}/secciones/informacion_medica`,
    {
      datos: {
        ...informacion.body.datos,
        ...COMPLETAS.informacion_medica,
        diagnostico: informacion.body.datos.diagnostico,
      },
    },
    { ifMatch: informacion.headers.etag, esperado: 200 },
  );
  for (const seccion of ['antecedentes_medicos', 'crecimiento_movilidad']) {
    await voluntario.api.put(
      `/solicitudes/${id}/secciones/${seccion}`,
      { datos: COMPLETAS[seccion] },
      { esperado: 200 },
    );
  }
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

  // La familia envía a revisión de Vanguardia.
  const envio = await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  expect(envio.body.solicitud.estado).toBe('EN_REVISION');
  expect(envio.body.faltantes.every((x) => x.motivo === 'sin_validar')).toBe(true);
  expect((await db.Solicitud.findByPk(id)).estado).toBe('EN_REVISION');

  // El coordinador valida los documentos y confirma el expediente.
  for (const documento of [fotos, radiografias, certificacion]) {
    await coordinador.api.post(`/documentos/${documento.id}/validar`, {}, { esperado: 200 });
  }
  const validacion = await coordinador.api.get(`/solicitudes/${id}/validacion`, 200);
  expect(validacion.body.listoParaConfirmar).toBe(true);
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  expect((await db.Solicitud.findByPk(id)).estado).toBe('EN_EVALUACION');

  // Sugerencia de ruta y decisión: Honduras.
  const sugerida = await coordinador.api.get(`/solicitudes/${id}/ruta-sugerida`, 200);
  expect(sugerida.body.rutaSugerida).toEqual(expect.any(String));
  await coordinador.api.post(
    `/solicitudes/${id}/evaluaciones`,
    {
      rutaDecidida: 'HONDURAS',
      justificacion: 'Dictamen ficticio: la atención está disponible en el país.',
      evaluadorNombre: 'Médico Evaluador Ficticio',
      evaluadorCargo: 'Comité médico (prueba)',
      tipoDictamen: 'comite_medico',
      fechaDictamen: e.hoyLocal(),
    },
    { esperado: 201 },
  );

  // Proveedor local (administrador) y derivación.
  const proveedor = await administrador.api.post(
    '/admin/proveedores-locales',
    {
      nombre: 'Clínica Ficticia del Recorrido',
      tipo: 'clinica',
      departamentoCodigo: '08',
      municipioCodigo: '0801',
      especialidades: ['ortopedia_pediatrica'],
    },
    { esperado: 201 },
  );
  const cita = await coordinador.api.post(
    `/solicitudes/${id}/derivaciones-locales`,
    {
      proveedorId: proveedor.body.id,
      especialidad: 'ortopedia_pediatrica',
      fechaCita: e.enDias(7),
    },
    { esperado: 201 },
  );
  expect(cita.body.solicitud.estado).toBe('DERIVADA_HN');
  expect((await db.Solicitud.findByPk(id)).estado).toBe('DERIVADA_HN');

  // No asistió: el caso queda derivado y se reprograma.
  await coordinador.api.patch(
    `/derivaciones-locales/${cita.body.derivacion.id}`,
    { estado: 'no_asistio', observaciones: 'No llegó a la cita (ficticio)' },
    { esperado: 200 },
  );
  expect((await db.Solicitud.findByPk(id)).estado).toBe('DERIVADA_HN');
  const reprogramada = await coordinador.api.post(
    `/solicitudes/${id}/derivaciones-locales`,
    {
      proveedorId: proveedor.body.id,
      especialidad: 'ortopedia_pediatrica',
      fechaCita: e.enDias(14),
    },
    { esperado: 201 },
  );
  expect(reprogramada.body.derivacion.reemplazaA).toBe(cita.body.derivacion.id);
  await coordinador.api.patch(
    `/derivaciones-locales/${reprogramada.body.derivacion.id}`,
    { estado: 'atendida' },
    { esperado: 200 },
  );
  await e.procesarCola();
  expect((await db.Solicitud.findByPk(id)).estado).toBe('ATENDIDA_HN');

  // Historial, línea de tiempo (30), notificaciones y bitácora.
  expect(await e.historial(id)).toEqual([
    'BORRADOR',
    'CAPTURA',
    'EN_REVISION',
    'EN_EVALUACION',
    'DERIVADA_HN',
    'ATENDIDA_HN',
  ]);
  const seguimiento = await familia.api.get(`/solicitudes/${id}/seguimiento`, 200);
  expect(seguimiento.body).toMatchObject({ estado: 'ATENDIDA_HN', ruta: 'HONDURAS' });
  expect(seguimiento.body.pasos.map((x) => [x.codigo, x.estado])).toEqual([
    ['SOLICITUD_CREADA', 'completado'],
    ['CAPTURA', 'completado'],
    ['EN_REVISION', 'completado'],
    ['EVALUACION_RUTA', 'completado'],
    ['DERIVADA_HN', 'completado'],
    ['ATENDIDA_HN', 'completado'],
  ]);
  expect(seguimiento.body.pasos[4].cita.fecha).toBe(e.enDias(14));

  expect(await e.tiposNotificados(familia.usuario.id)).toEqual([
    'SOLICITUD_ENVIADA',
    'CAMBIO_ESTADO',
    'RUTA_DECIDIDA',
    'CITA_PROGRAMADA',
    'CITA_ACTUALIZADA',
    'CAMBIO_ESTADO',
  ]);
  expect(await e.acciones(id)).toEqual(
    expect.arrayContaining([
      'asignaciones.asignar',
      'secciones.fusionar_ocr',
      'ocr.confirmar_revision',
      'solicitud.enviar',
      'documentos.validar',
      'solicitud.confirmar_evaluacion',
      'evaluaciones.registrar',
      'derivaciones.crear',
      'derivaciones.no_asistio',
      'derivaciones.reprogramar',
      'derivaciones.atendida',
      'solicitud.registrar_atencion',
    ]),
  );

  // La familia ve la ruta en lenguaje claro: sin la justificación ni el dictamen médico.
  const ruta = await familia.api.get(`/solicitudes/${id}/ruta`, 200);
  expect(ruta.body).toMatchObject({ rutaDecidida: 'HONDURAS', siguientePaso: 'ATENDIDO' });
  const textoRuta = JSON.stringify(ruta.body);
  expect(textoRuta).not.toContain('Dictamen ficticio');
  expect(textoRuta).not.toContain('Médico Evaluador Ficticio');
});
