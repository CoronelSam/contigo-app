'use strict';

// Recorrido 5: sincronización sin conexión. El teléfono reintenta 3 veces el mismo documento y las
// mismas páginas con el mismo id y la misma Idempotency-Key: nada se duplica.

const crypto = require('node:crypto');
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

test('3 reintentos del documento, sus páginas y el envío no duplican nada', async () => {
  const familia = await e.registrarFamilia();
  const nino = await e.ninoConResponsable(familia);
  const { body } = await familia.api.post(
    '/solicitudes',
    { pacienteId: nino.id },
    { esperado: 201 },
  );
  const id = body.id;
  await familia.api.put(`/solicitudes/${id}/modalidad`, { modalidad: 'fotos' }, { esperado: 200 });

  // El documento con el id generado en el teléfono.
  const documentoId = crypto.randomUUID();
  const claveDocumento = crypto.randomUUID();
  const cuerpo = { id: documentoId, tipoDocumentoId: await e.idTipo('fotos_condicion') };
  const respuestas = [];
  for (let i = 0; i < 3; i += 1) {
    respuestas.push(
      await familia.api.post(`/solicitudes/${id}/documentos`, cuerpo, { clave: claveDocumento }),
    );
  }
  expect(respuestas.map((r) => r.status)).toEqual([201, 201, 201]);
  expect(respuestas.map((r) => r.headers['idempotency-replayed'])).toEqual([
    undefined,
    'true',
    'true',
  ]);
  expect(new Set(respuestas.map((r) => r.body.id))).toEqual(new Set([documentoId]));
  // Sin la clave (otra sesión del teléfono), el mismo id devuelve el que ya existe.
  const sinClave = await familia.api.post(`/solicitudes/${id}/documentos`, cuerpo);
  expect([sinClave.status, sinClave.body.id]).toEqual([200, documentoId]);

  // Dos páginas, cada una enviada 3 veces con su clave.
  const paginas = [await e.imagen(1), await e.imagen(2)];
  for (const [n, imagen] of paginas.entries()) {
    const clave = crypto.randomUUID();
    const ids = [];
    for (let i = 0; i < 3; i += 1) {
      const res = await familia.api.pagina(documentoId, imagen, { clave });
      ids.push(res.body.id);
      if (i > 0) expect(res.headers['idempotency-replayed']).toBe('true');
    }
    expect(new Set(ids).size).toBe(1);
    expect(n).toBeLessThan(2);
  }
  // La misma foto con otra clave (el teléfono la volvió a encolar) tampoco se duplica.
  const repetida = await familia.api.pagina(documentoId, paginas[0], { esperado: 200 });
  expect(repetida.body.orden).toBe(1);
  expect(await db.DocumentoPagina.count({ where: { documentoId } })).toBe(2);
  expect(
    await db.Archivo.count({ where: { clave: { [db.Sequelize.Op.like]: 'documentos/%' } } }),
  ).toBe(2);

  await familia.api.post(
    `/documentos/${documentoId}/finalizar`,
    { paginasDeclaradas: 2 },
    { esperado: 200 },
  );

  // El envío reintentado 3 veces con la misma clave: un solo cambio de estado y un solo aviso.
  const claveEnvio = crypto.randomUUID();
  for (let i = 0; i < 3; i += 1) {
    await familia.api.post(`/solicitudes/${id}/enviar`, {}, { clave: claveEnvio, esperado: 200 });
  }
  await e.procesarCola();
  expect(await e.historial(id)).toEqual(['BORRADOR', 'CAPTURA', 'EN_REVISION']);
  expect(await e.tiposNotificados(familia.usuario.id)).toEqual(['SOLICITUD_ENVIADA']);
  expect(await db.Documento.count({ where: { solicitudId: id } })).toBe(1);
  const acciones = await e.acciones(id);
  expect(acciones.filter((a) => a === 'documentos.crear')).toHaveLength(1);
  expect(acciones.filter((a) => a === 'documentos.agregar_pagina')).toHaveLength(2);
  expect(acciones.filter((a) => a === 'solicitud.enviar')).toHaveLength(1);
});
