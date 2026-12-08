'use strict';

// Listados por solicitud: paquetes, envíos y respuestas de Shriners. Permiten que cualquier
// coordinador, desde cualquier dispositivo, vea lo que ya se generó o registró en el caso.

const crypto = require('node:crypto');
const db = require('../../../models');
const f = require('../../../../test/factories');
const { limpiarBase } = require('../../../../test/helpers/db');
const { api } = require('../../../../test/helpers/app');
const { tokenPara } = require('../../../../test/helpers/auth');
const { hoyIso } = require('../paquetes.util');
const { con } = require('./ayudantes');

let coord;
let tc;

beforeEach(async () => {
  await limpiarBase();
  coord = await f.crearUsuario({ rol: 'coordinador' });
  tc = await tokenPara(coord);
});

const listar = (solicitudId, recurso, token = tc) =>
  con(api().get(`/api/v1/solicitudes/${solicitudId}/${recurso}`), token);

/** Fija la fecha de creación de una fila para ordenar sin depender del reloj. */
async function fechar(tabla, id, fecha) {
  await db.sequelize.query(`UPDATE ${tabla} SET created_at = :fecha WHERE id = :id`, {
    replacements: { fecha, id },
  });
}

/** Caso enviado a Shriners con una respuesta que pide información adicional. */
async function casoConRespuesta() {
  const caso = await f.crearPaqueteCompleto({ coordinador: coord });
  const envio = (
    await con(api().post(`/api/v1/solicitudes/${caso.solicitud.id}/envios`), tc)
      .send({
        paqueteId: caso.paquete.id,
        destino: 'INTERNACIONAL',
        fecha: hoyIso(),
        metodo: 'mensajeria',
        guia: 'GUIA-FICTICIA-002',
      })
      .expect(201)
  ).body.envio;
  const respuesta = (
    await con(api().post(`/api/v1/solicitudes/${caso.solicitud.id}/respuestas`), tc)
      .send({ fecha: hoyIso(), resultado: 'informacion_adicional' })
      .expect(201)
  ).body.respuesta;
  return { ...caso, envio, respuesta };
}

describe('GET /solicitudes/:id/paquetes', () => {
  test('sin paquetes → lista vacía', async () => {
    const solicitud = await f.crearSolicitud({ estado: 'COMPLETA', rutaDecidida: 'INTERNACIONAL' });
    expect((await listar(solicitud.id, 'paquetes').expect(200)).body).toEqual([]);
  });

  test('todos los paquetes del caso, del más reciente al más antiguo, con el formato de GET /paquetes/:id', async () => {
    const { solicitud, paquete: final } = await f.crearPaqueteCompleto({ coordinador: coord });
    const borrador = await f.crearPaquetePdf({
      solicitud,
      tipo: 'borrador',
      generadoPor: coord.id,
    });
    const fallido = await f.crearPaquetePdf({ solicitud, estado: 'fallido', error: 'X_FICTICIO' });
    await fechar('paquetes_pdf', borrador.id, '2026-11-01T10:00:00Z');
    await fechar('paquetes_pdf', fallido.id, '2026-11-02T10:00:00Z');
    await fechar('paquetes_pdf', final.id, '2026-11-03T10:00:00Z');
    await f.crearPaquetePdf(); // de otra solicitud: no aparece

    const res = await listar(solicitud.id, 'paquetes').expect(200);
    expect(res.body.map((p) => p.id)).toEqual([final.id, fallido.id, borrador.id]);
    const detalle = await con(api().get(`/api/v1/paquetes/${final.id}`), tc).expect(200);
    expect(res.body[0]).toEqual(detalle.body);
    expect(res.body[0]).toMatchObject({
      tipo: 'final',
      estado: 'listo',
      generadoPor: { id: coord.id, nombre: expect.any(String) },
      revision: { revisadoPor: { id: coord.id, nombre: expect.any(String) } },
    });
    expect(res.body[1]).toMatchObject({ estado: 'fallido', error: 'X_FICTICIO', revision: null });
    expect(res.body[2]).toMatchObject({ tipo: 'borrador', revision: null });
  });
});

describe('GET /solicitudes/:id/envios y /respuestas', () => {
  test('sin registros → listas vacías', async () => {
    const solicitud = await f.crearSolicitud({ estado: 'COMPLETA', rutaDecidida: 'MEXICO' });
    expect((await listar(solicitud.id, 'envios').expect(200)).body).toEqual([]);
    expect((await listar(solicitud.id, 'respuestas').expect(200)).body).toEqual([]);
  });

  test('devuelven lo mismo que se registró, solo del caso', async () => {
    const { solicitud, envio, respuesta } = await casoConRespuesta();
    await casoConRespuesta(); // otro caso: no aparece

    expect((await listar(solicitud.id, 'envios').expect(200)).body).toEqual([envio]);
    const respuestas = (await listar(solicitud.id, 'respuestas').expect(200)).body;
    expect(respuestas).toEqual([respuesta]);
    expect(respuestas[0].envioId).toBe(envio.id);
  });

  test('varios envíos y respuestas, del más reciente al más antiguo', async () => {
    const { solicitud, paquete, envio, respuesta } = await casoConRespuesta();
    const envio2 = await db.Envio.create({
      solicitudId: solicitud.id,
      paquetePdfId: paquete.id,
      destino: 'INTERNACIONAL',
      fecha: hoyIso(),
      metodo: 'correo',
      registradoPor: coord.id,
    });
    const respuesta2 = await db.RespuestaShriners.create({
      solicitudId: solicitud.id,
      envioId: envio2.id,
      fecha: hoyIso(),
      resultado: 'aceptada',
      registradoPor: coord.id,
    });
    await fechar('envios', envio.id, '2026-11-01T10:00:00Z');
    await fechar('envios', envio2.id, '2026-11-05T10:00:00Z');
    await fechar('respuestas_shriners', respuesta.id, '2026-11-02T10:00:00Z');
    await fechar('respuestas_shriners', respuesta2.id, '2026-11-06T10:00:00Z');

    const envios = (await listar(solicitud.id, 'envios').expect(200)).body;
    expect(envios.map((e) => e.id)).toEqual([envio2.id, envio.id]);
    expect(envios[0]).toMatchObject({ metodo: 'correo', guia: null, paqueteId: paquete.id });
    const respuestas = (await listar(solicitud.id, 'respuestas').expect(200)).body;
    expect(respuestas.map((r) => [r.id, r.envioId, r.resultado])).toEqual([
      [respuesta2.id, envio2.id, 'aceptada'],
      [respuesta.id, envio.id, 'informacion_adicional'],
    ]);
  });
});

describe('acceso a los listados', () => {
  const RECURSOS = ['paquetes', 'envios', 'respuestas'];

  test('familia y voluntario del caso → 403; sin token → 401', async () => {
    const familia = await f.crearFamilia();
    const solicitud = await f.crearSolicitud({
      paciente: familia.paciente,
      estado: 'ENVIADA',
      rutaDecidida: 'INTERNACIONAL',
    });
    const voluntario = await f.crearUsuario({ rol: 'voluntario' });
    await f.crearAsignacion({ solicitud, voluntario });
    const tokens = [await tokenPara(familia.usuario), await tokenPara(voluntario)];
    for (const recurso of RECURSOS) {
      for (const t of tokens) {
        expect((await listar(solicitud.id, recurso, t).expect(403)).body.codigo).toBe(
          'SIN_PERMISO',
        );
      }
      await listar(solicitud.id, recurso, 'token-invalido').expect(401);
    }
  });

  test('id inválido → 400; solicitud inexistente → 404', async () => {
    for (const recurso of RECURSOS) {
      expect((await listar('no-es-uuid', recurso).expect(400)).body.codigo).toBe('VALIDACION');
      expect((await listar(crypto.randomUUID(), recurso).expect(404)).body.codigo).toBe(
        'NO_ENCONTRADO',
      );
    }
  });
});
