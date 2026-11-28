'use strict';

// Recorrido 4: el voluntario pide una nueva captura en CAPTURA y en EN_REVISION. El caso vuelve a
// la familia para corregir y nunca llega a DENEGADA.

const db = require('../../src/models');
const cola = require('../../src/core/cola');
const eventos = require('../../src/core/eventos');
const { limpiarBase } = require('../helpers/db');
const e = require('./ayudantes');

jest.setTimeout(60_000);

beforeEach(async () => {
  await limpiarBase();
  cola.vaciar();
});
afterEach(() => eventos.esperarEventos());

const solicitud = (id) => db.Solicitud.findByPk(id);

test('nueva captura en CAPTURA y en EN_REVISION: corrección, versión nueva y sin DENEGADA', async () => {
  const familia = await e.registrarFamilia();
  const coordinador = await e.personal('coordinador');
  const voluntario = await e.personal('voluntario');
  const nino = await e.ninoConResponsable(familia);
  const { body } = await familia.api.post(
    '/solicitudes',
    { pacienteId: nino.id },
    { esperado: 201 },
  );
  const id = body.id;
  await familia.api.put(`/solicitudes/${id}/modalidad`, { modalidad: 'fotos' }, { esperado: 200 });
  await coordinador.api.post(
    `/solicitudes/${id}/asignaciones`,
    { voluntarioId: voluntario.usuario.id },
    { esperado: 201 },
  );

  // En CAPTURA: la foto salió borrosa.
  const fotos = await e.capturar(familia.api, id, 'fotos_condicion', { semilla: 1 });
  await voluntario.api.post(
    `/documentos/${fotos.id}/correcciones`,
    { motivo: 'imagen_borrosa', observaciones: 'La foto salió movida (ficticio).' },
    { esperado: 201 },
  );
  expect((await solicitud(id)).estado).toBe('CAPTURA');
  expect((await db.Documento.findByPk(fotos.id)).estado).toBe('RECHAZADO');
  const { body: correcciones } = await familia.api.get(`/solicitudes/${id}/correcciones`, 200);
  expect(correcciones.datos ?? correcciones).toEqual(
    expect.arrayContaining([
      expect.objectContaining({ motivo: 'imagen_borrosa', estado: 'abierta' }),
    ]),
  );

  // La familia vuelve a capturar: versión nueva y la corrección se cierra.
  const otraVez = await e.capturar(familia.api, id, 'fotos_condicion', { semilla: 7 });
  expect(otraVez.id).not.toBe(fotos.id);
  expect(otraVez.version).toBe(2);
  const abiertas = await db.SolicitudCorreccion.count({
    where: { solicitudId: id, estado: 'abierta' },
  });
  expect(abiertas).toBe(0);

  // En EN_REVISION: otra nueva captura lleva el caso a INFO_ADICIONAL.
  const radiografias = await e.capturar(familia.api, id, 'radiografias_informes', { semilla: 2 });
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  expect((await solicitud(id)).estado).toBe('EN_REVISION');
  await voluntario.api.post(
    `/documentos/${radiografias.id}/correcciones`,
    { motivo: 'pagina_incompleta' },
    { esperado: 201 },
  );
  expect((await solicitud(id)).estado).toBe('INFO_ADICIONAL');
  await e.capturar(familia.api, id, 'radiografias_informes', { semilla: 8 });
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  await e.procesarCola();
  expect((await solicitud(id)).estado).toBe('EN_REVISION');

  const estados = await e.historial(id);
  expect(estados).toEqual(['BORRADOR', 'CAPTURA', 'EN_REVISION', 'INFO_ADICIONAL', 'EN_REVISION']);
  expect(estados).not.toContain('DENEGADA');
  const notificaciones = await e.tiposNotificados(familia.usuario.id);
  expect(notificaciones.filter((t) => t === 'CORRECCION_SOLICITADA')).toHaveLength(2);
  expect(await e.acciones(id)).toEqual(
    expect.arrayContaining([
      'documentos.pedir_nueva_captura',
      'documentos.nueva_version',
      'solicitud.solicitar_correccion',
    ]),
  );

  // La línea de tiempo marca la corrección como evento, no como un rechazo.
  const seguimiento = await familia.api.get(`/solicitudes/${id}/seguimiento`, 200);
  const enRevision = seguimiento.body.pasos.find((x) => x.codigo === 'EN_REVISION');
  expect(enRevision.eventos.map((x) => x.codigo)).toContain('INFO_ADICIONAL');
  expect(JSON.stringify(seguimiento.body)).not.toContain('DENEGADA');
});
