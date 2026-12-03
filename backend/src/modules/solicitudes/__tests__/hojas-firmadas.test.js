'use strict';

// B1: la hoja firmada de cada consentimiento se vincula sola por tipo de documento, la suba la
// familia o el voluntario en jornada, y en cualquier orden respecto de la decisión. Todos los datos
// son ficticios.

const db = require('../../../models');
const f = require('../../../../test/factories');
const eventos = require('../../../core/eventos');
const { limpiarBase } = require('../../../../test/helpers/db');
const { tokenPara } = require('../../../../test/helpers/auth');
const e = require('../../../../test/e2e/ayudantes');
const { recalcularPorDocumento } = require('../consentimientos.service');
const { COMPLETAS } = require('./ayudantes');

jest.setTimeout(60_000);

const VINCULAR = 'consentimientos.vincular_hoja_firmada';

beforeEach(() => limpiarBase());
// Los handlers de eventos corren tras el commit: que terminen antes de limpiar la base.
afterEach(() => eventos.esperarEventos());

/** Familia con una solicitud en PAQUETE_EXTERIOR del programa internacional (pide las hojas). */
async function casoEnPaquete() {
  const familia = await f.crearFamilia();
  const solicitud = await f.crearSolicitud({
    paciente: familia.paciente,
    estado: 'PAQUETE_EXTERIOR',
    rutaDecidida: 'INTERNACIONAL',
  });
  return { ...familia, solicitud, api: e.cliente(await tokenPara(familia.usuario)) };
}

const consentimiento = (solicitudId, tipo) =>
  db.Consentimiento.findOne({ where: { solicitudId, tipo } });
const vinculos = (solicitudId) => db.Bitacora.count({ where: { solicitudId, accion: VINCULAR } });

/** Abre el texto y decide con el cuerpo indicado (sin `documentoFirmadoId` si no viene). */
async function decidirCon(cliente, solicitudId, tipo, cuerpo) {
  const { body: textos } = await cliente.get('/consentimientos/textos', 200);
  const texto = textos.find((t) => t.tipo === tipo);
  await cliente.post(
    `/consentimientos/textos/${texto.id}/abierto`,
    { solicitudId },
    { esperado: 200 },
  );
  return cliente.put(
    `/solicitudes/${solicitudId}/consentimientos/${tipo}`,
    { textoId: texto.id, ...cuerpo },
    { esperado: 200 },
  );
}

/** Consentimientos del resumen que ve la familia, por tipo. */
async function vistaFamilia(cliente, solicitudId) {
  const { body } = await cliente.get(`/solicitudes/${solicitudId}`, 200);
  return Object.fromEntries(body.consentimientos.map((c) => [c.tipo, c]));
}

test('acepta sin hoja, sube las hojas y envía: confirmar-completo ya no responde 409', async () => {
  const familia = await e.registrarFamilia();
  const coordinador = await e.personal('coordinador');
  const { id } = await e.hastaEvaluacion(familia, coordinador, COMPLETAS);
  await coordinador.api.post(`/solicitudes/${id}/evaluaciones`, e.EVALUACION('INTERNACIONAL'), {
    esperado: 201,
  });

  // La familia decide sin `documentoFirmadoId`, como lo hace hoy la app.
  await e.decidirConsentimiento(familia.api, id, 'marketing', 'no_acepta');
  for (const tipo of ['divulgacion_informacion_medica', 'telesalud', 'condiciones_atencion']) {
    const { body } = await e.decidirConsentimiento(familia.api, id, tipo, 'acepta');
    expect(body).toMatchObject({ documentoFirmadoId: null, firmaPendiente: true });
  }

  const hojas = await e.capturarPendientes(familia.api, id);
  expect(hojas.map((h) => h.tipoDocumento.codigo).sort()).toEqual([
    'consentimiento_condiciones_firmado',
    'consentimiento_divulgacion_firmado',
    'consentimiento_telesalud_firmado',
  ]);
  await eventos.esperarEventos();
  const hojaDe = (codigo) => hojas.find((h) => h.tipoDocumento.codigo === codigo).id;
  expect(await consentimiento(id, 'divulgacion_informacion_medica')).toMatchObject({
    documentoFirmadoId: hojaDe('consentimiento_divulgacion_firmado'),
    estadoFirma: 'pendiente',
  });
  expect(await consentimiento(id, 'telesalud')).toMatchObject({
    documentoFirmadoId: hojaDe('consentimiento_telesalud_firmado'),
  });
  expect(await consentimiento(id, 'condiciones_atencion')).toMatchObject({
    documentoFirmadoId: hojaDe('consentimiento_condiciones_firmado'),
  });
  // Lo que no se acepta no se vincula.
  expect(await consentimiento(id, 'marketing')).toMatchObject({
    documentoFirmadoId: null,
    estadoFirma: 'no_aplica',
  });

  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  await e.validarCapturados(coordinador.api, id);
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  expect((await db.Solicitud.findByPk(id)).estado).toBe('COMPLETA');

  await eventos.esperarEventos();
  const filas = await db.Consentimiento.findAll({ where: { solicitudId: id } });
  expect(Object.fromEntries(filas.map((c) => [c.tipo, c.estadoFirma]))).toEqual({
    divulgacion_informacion_medica: 'firmado',
    telesalud: 'firmado',
    condiciones_atencion: 'firmado',
    marketing: 'no_aplica',
  });
  expect(await vinculos(id)).toBe(3);
  expect(await e.acciones(id)).toEqual(expect.arrayContaining([VINCULAR, 'consentimientos.firma']));
});

test('orden inverso: sube la hoja y después decide sin documentoFirmadoId', async () => {
  const ctx = await casoEnPaquete();
  const coordinador = await e.personal('coordinador');
  const hoja = await e.capturar(ctx.api, ctx.solicitud.id, 'consentimiento_divulgacion_firmado');
  await eventos.esperarEventos();
  // Sin decisión no hay nada que vincular todavía.
  expect(await consentimiento(ctx.solicitud.id, 'divulgacion_informacion_medica')).toBeNull();

  const { body } = await decidirCon(ctx.api, ctx.solicitud.id, 'divulgacion_informacion_medica', {
    decision: 'acepta',
  });
  expect(body).toMatchObject({
    documentoFirmadoId: hoja.id,
    estadoFirma: 'pendiente',
    firmaPendiente: true,
  });
  expect(await vinculos(ctx.solicitud.id)).toBe(1);

  await coordinador.api.post(`/documentos/${hoja.id}/validar`, {}, { esperado: 200 });
  await eventos.esperarEventos();
  expect(await consentimiento(ctx.solicitud.id, 'divulgacion_informacion_medica')).toMatchObject({
    documentoFirmadoId: hoja.id,
    estadoFirma: 'firmado',
  });

  // Abrir el texto en otro idioma anula la decisión y el vínculo; al decidir de nuevo (con
  // `documentoFirmadoId: null`) se vuelve a tomar la hoja, que ya está validada.
  const { body: textos } = await ctx.api.get('/consentimientos/textos?idioma=en', 200);
  const en = textos.find((t) => t.tipo === 'divulgacion_informacion_medica');
  await ctx.api.post(
    `/consentimientos/textos/${en.id}/abierto`,
    { solicitudId: ctx.solicitud.id },
    { esperado: 200 },
  );
  expect(await consentimiento(ctx.solicitud.id, 'divulgacion_informacion_medica')).toMatchObject({
    decision: null,
    documentoFirmadoId: null,
  });
  const otraVez = await ctx.api.put(
    `/solicitudes/${ctx.solicitud.id}/consentimientos/divulgacion_informacion_medica`,
    { decision: 'acepta', textoId: en.id, documentoFirmadoId: null },
    { esperado: 200 },
  );
  expect(otraVez.body).toMatchObject({
    documentoFirmadoId: hoja.id,
    estadoFirma: 'firmado',
    firmaPendiente: false,
  });
});

test('la hoja que captura el voluntario en jornada queda vinculada', async () => {
  const ctx = await casoEnPaquete();
  const coordinador = await e.personal('coordinador');
  const voluntario = await e.personal('voluntario');
  await f.crearAsignacion({ solicitud: ctx.solicitud, voluntario: voluntario.usuario });
  await decidirCon(ctx.api, ctx.solicitud.id, 'telesalud', { decision: 'acepta' });

  const creado = await voluntario.api.post(
    `/solicitudes/${ctx.solicitud.id}/documentos`,
    { tipoDocumentoId: await e.idTipo('consentimiento_telesalud_firmado'), origen: 'jornada' },
    { esperado: 201 },
  );
  await voluntario.api.pagina(creado.body.id, await e.imagen(7));
  await voluntario.api.post(
    `/documentos/${creado.body.id}/finalizar`,
    { paginasDeclaradas: 1 },
    { esperado: 200 },
  );
  await eventos.esperarEventos();
  expect(await db.Documento.findByPk(creado.body.id)).toMatchObject({
    origen: 'jornada',
    capturadoPor: voluntario.usuario.id,
  });
  expect(await consentimiento(ctx.solicitud.id, 'telesalud')).toMatchObject({
    documentoFirmadoId: creado.body.id,
    estadoFirma: 'pendiente',
  });
  expect(await vinculos(ctx.solicitud.id)).toBe(1);

  await coordinador.api.post(`/documentos/${creado.body.id}/validar`, {}, { esperado: 200 });
  await eventos.esperarEventos();
  expect((await consentimiento(ctx.solicitud.id, 'telesalud')).estadoFirma).toBe('firmado');
  expect((await vistaFamilia(ctx.api, ctx.solicitud.id)).telesalud).toMatchObject({
    documentoFirmadoId: creado.body.id,
    estadoFirma: 'firmado',
    firmaPendiente: false,
  });
});

describe('lo que el vínculo automático no hace', () => {
  test('no pisa un vínculo explícito ni lo mueve a una versión que ya no es vigente', async () => {
    const ctx = await casoEnPaquete();
    const hoja = await e.capturar(ctx.api, ctx.solicitud.id, 'consentimiento_divulgacion_firmado');
    await decidirCon(ctx.api, ctx.solicitud.id, 'divulgacion_informacion_medica', {
      decision: 'acepta',
      documentoFirmadoId: hoja.id,
    });
    await eventos.esperarEventos();

    // Llega tarde el evento de una versión anterior, validada pero ya no vigente.
    const vieja = await f.crearDocumento({
      solicitud: ctx.solicitud,
      tipo: 'consentimiento_divulgacion_firmado',
      estado: 'VALIDADO',
      vigente: false,
    });
    await recalcularPorDocumento({ documentoId: vieja.id });
    // Decidir otra vez sin `documentoFirmadoId` conserva la hoja vinculada.
    await decidirCon(ctx.api, ctx.solicitud.id, 'divulgacion_informacion_medica', {
      decision: 'acepta',
    });
    await eventos.esperarEventos();

    expect(await consentimiento(ctx.solicitud.id, 'divulgacion_informacion_medica')).toMatchObject({
      documentoFirmadoId: hoja.id,
      estadoFirma: 'pendiente',
    });
    expect(await vinculos(ctx.solicitud.id)).toBe(0);
    expect(
      (await vistaFamilia(ctx.api, ctx.solicitud.id)).divulgacion_informacion_medica,
    ).toMatchObject({ estadoFirma: 'pendiente', firmaPendiente: true });
  });

  test('no vincula lo que no se acepta, ni al decidir ni al validar la hoja', async () => {
    const ctx = await casoEnPaquete();
    const coordinador = await e.personal('coordinador');
    const hoja = await e.capturar(ctx.api, ctx.solicitud.id, 'consentimiento_marketing_firmado');
    const { body } = await decidirCon(ctx.api, ctx.solicitud.id, 'marketing', {
      decision: 'no_acepta',
    });
    expect(body).toMatchObject({ documentoFirmadoId: null, estadoFirma: 'no_aplica' });

    await coordinador.api.post(`/documentos/${hoja.id}/validar`, {}, { esperado: 200 });
    await eventos.esperarEventos();
    expect(await consentimiento(ctx.solicitud.id, 'marketing')).toMatchObject({
      documentoFirmadoId: null,
      estadoFirma: 'no_aplica',
    });
    expect(await vinculos(ctx.solicitud.id)).toBe(0);
    expect((await vistaFamilia(ctx.api, ctx.solicitud.id)).marketing).toMatchObject({
      decision: 'no_acepta',
      firmaPendiente: false,
    });
  });

  test('nunca vincula ni cuenta la hoja de otra solicitud', async () => {
    const ctx = await casoEnPaquete();
    const otra = await casoEnPaquete();
    const ajena = await f.crearDocumento({
      solicitud: otra.solicitud,
      tipo: 'consentimiento_condiciones_firmado',
      estado: 'VALIDADO',
    });

    const { body } = await decidirCon(ctx.api, ctx.solicitud.id, 'condiciones_atencion', {
      decision: 'acepta',
    });
    expect(body).toMatchObject({ documentoFirmadoId: null, firmaPendiente: true });
    await recalcularPorDocumento({ documentoId: ajena.id });

    expect(await consentimiento(ctx.solicitud.id, 'condiciones_atencion')).toMatchObject({
      documentoFirmadoId: null,
      estadoFirma: 'pendiente',
    });
    expect(await vinculos(ctx.solicitud.id)).toBe(0);
    expect((await vistaFamilia(ctx.api, ctx.solicitud.id)).condiciones_atencion).toMatchObject({
      estadoFirma: 'pendiente',
      firmaPendiente: true,
    });
    // Indicarla a mano tampoco sirve.
    const { body: textos } = await ctx.api.get('/consentimientos/textos', 200);
    const r = await ctx.api.put(
      `/solicitudes/${ctx.solicitud.id}/consentimientos/condiciones_atencion`,
      {
        decision: 'acepta',
        textoId: textos.find((t) => t.tipo === 'condiciones_atencion').id,
        documentoFirmadoId: ajena.id,
      },
      { esperado: 400 },
    );
    expect(r.body.campos).toEqual({ documentoFirmadoId: 'NO_CORRESPONDE' });
  });
});

describe('versiones y rechazos', () => {
  test('rechazar la hoja validada deja la firma pendiente; la versión nueva mueve el vínculo', async () => {
    const ctx = await casoEnPaquete();
    const coordinador = await e.personal('coordinador');
    await decidirCon(ctx.api, ctx.solicitud.id, 'telesalud', { decision: 'acepta' });
    const v1 = await e.capturar(ctx.api, ctx.solicitud.id, 'consentimiento_telesalud_firmado');
    await coordinador.api.post(`/documentos/${v1.id}/validar`, {}, { esperado: 200 });
    await eventos.esperarEventos();
    expect(await consentimiento(ctx.solicitud.id, 'telesalud')).toMatchObject({
      documentoFirmadoId: v1.id,
      estadoFirma: 'firmado',
    });

    await coordinador.api.post(
      `/documentos/${v1.id}/rechazar`,
      { motivo: 'texto_ilegible' },
      { esperado: 201 },
    );
    await eventos.esperarEventos();
    expect(await consentimiento(ctx.solicitud.id, 'telesalud')).toMatchObject({
      documentoFirmadoId: v1.id,
      estadoFirma: 'pendiente',
    });
    expect((await vistaFamilia(ctx.api, ctx.solicitud.id)).telesalud.firmaPendiente).toBe(true);

    const v2 = await e.capturar(ctx.api, ctx.solicitud.id, 'consentimiento_telesalud_firmado', {
      semilla: 2,
    });
    expect(v2).toMatchObject({ version: 2, reemplazaA: v1.id });
    await eventos.esperarEventos();
    expect(await consentimiento(ctx.solicitud.id, 'telesalud')).toMatchObject({
      documentoFirmadoId: v2.id,
      estadoFirma: 'pendiente',
    });
    await coordinador.api.post(`/documentos/${v2.id}/validar`, {}, { esperado: 200 });
    await eventos.esperarEventos();
    expect((await consentimiento(ctx.solicitud.id, 'telesalud')).estadoFirma).toBe('firmado');
  });

  test('un vínculo a una versión que dejó de ser vigente pasa a la vigente; recalcular dos veces deja lo mismo', async () => {
    const ctx = await casoEnPaquete();
    const tipo = 'consentimiento_condiciones_firmado';
    const v1 = await f.crearDocumento({ solicitud: ctx.solicitud, tipo, vigente: false });
    const v2 = await f.crearDocumento({
      solicitud: ctx.solicitud,
      tipo,
      version: 2,
      vigente: false,
      reemplazaA: v1.id,
    });
    const v3 = await f.crearDocumento({
      solicitud: ctx.solicitud,
      tipo,
      version: 3,
      reemplazaA: v2.id,
    });
    await db.Consentimiento.create({
      solicitudId: ctx.solicitud.id,
      tipo: 'condiciones_atencion',
      decision: 'acepta',
      decididoEn: new Date(),
      estadoFirma: 'pendiente',
      documentoFirmadoId: v1.id,
    });

    await recalcularPorDocumento({ documentoId: v3.id });
    await recalcularPorDocumento({ documentoId: v3.id });
    expect(await consentimiento(ctx.solicitud.id, 'condiciones_atencion')).toMatchObject({
      documentoFirmadoId: v3.id,
      estadoFirma: 'pendiente',
    });
    expect(await vinculos(ctx.solicitud.id)).toBe(1);

    await v3.update({ estado: 'VALIDADO' });
    await recalcularPorDocumento({ documentoId: v3.id });
    await recalcularPorDocumento({ documentoId: v3.id });
    expect(await consentimiento(ctx.solicitud.id, 'condiciones_atencion')).toMatchObject({
      documentoFirmadoId: v3.id,
      estadoFirma: 'firmado',
    });
    expect(await vinculos(ctx.solicitud.id)).toBe(1);
    expect(
      await db.Bitacora.count({
        where: { solicitudId: ctx.solicitud.id, accion: 'consentimientos.firma' },
      }),
    ).toBe(1);
  });
});
