'use strict';

// Integración del adaptador s3 contra un bucket de Cloudflare R2 de un ambiente de PRUEBAS.
// Solo corre si están las variables R2_PRUEBA_*; en local y en CI sin ellas se omite (la prueba
// sin red de almacenamiento-s3.test.js cubre encabezados y firmas).
//
// Usa un token "Object Read & Write" limitado a ese bucket. Nunca apuntes esto al bucket de
// producción: la prueba sube y borra objetos bajo `pruebas-integracion/`.
//
//   R2_PRUEBA_ENDPOINT=https://<cuenta>.r2.cloudflarestorage.com \
//   R2_PRUEBA_BUCKET=vanguardia-pruebas R2_PRUEBA_ACCESS_KEY=… R2_PRUEBA_SECRET_KEY=… \
//   pnpm exec jest --runInBand test/almacenamiento-r2.test.js

const crypto = require('node:crypto');
const { S3Client, DeleteObjectCommand } = require('@aws-sdk/client-s3');
const { crearAdaptadorS3, opcionesCliente } = require('../src/core/almacenamiento/s3');

const env = process.env;
const configurado = Boolean(
  env.R2_PRUEBA_ENDPOINT &&
  env.R2_PRUEBA_BUCKET &&
  env.R2_PRUEBA_ACCESS_KEY &&
  env.R2_PRUEBA_SECRET_KEY,
);
const describir = configurado ? describe : describe.skip;

describir('Cloudflare R2 real (ambiente de pruebas)', () => {
  const cfg = {
    endpoint: env.R2_PRUEBA_ENDPOINT,
    region: 'auto',
    bucket: env.R2_PRUEBA_BUCKET,
    accessKey: env.R2_PRUEBA_ACCESS_KEY,
    secretKey: env.R2_PRUEBA_SECRET_KEY,
    forcePathStyle: false,
    urlFirmadaSegundos: 300,
  };
  const clave = `pruebas-integracion/${crypto.randomUUID()}.txt`;
  const contenido = `Contenido ficticio de integración ${crypto.randomUUID()}`;
  let s3;

  beforeAll(() => {
    s3 = crearAdaptadorS3(cfg);
  });

  afterAll(async () => {
    const cliente = new S3Client(opcionesCliente(cfg, cfg.endpoint));
    await cliente.send(new DeleteObjectCommand({ Bucket: cfg.bucket, Key: clave }));
  });

  test('el token sirve para el chequeo de salud', async () => {
    await expect(s3.verificar()).resolves.toBe(true);
  });

  test('sube, comprueba, lee y descarga con una URL firmada de 5 minutos', async () => {
    expect(await s3.existeObjeto(clave)).toBe(false);
    await s3.subirObjeto({ clave, cuerpo: Buffer.from(contenido), mime: 'text/plain' });
    expect(await s3.existeObjeto(clave)).toBe(true);

    let leido = '';
    for await (const parte of await s3.leerObjeto(clave)) leido += parte;
    expect(leido).toBe(contenido);

    const url = await s3.urlFirmadaGet(clave);
    expect(new URL(url).searchParams.get('X-Amz-Expires')).toBe('300');
    const res = await fetch(url);
    expect(res.status).toBe(200);
    expect(await res.text()).toBe(contenido);

    // Sin firma, el bucket privado no entrega el objeto.
    const publica = new URL(url);
    publica.search = '';
    expect((await fetch(publica)).status).toBeGreaterThanOrEqual(400);
  });
});

if (!configurado) {
  test('R2 de pruebas sin configurar: se omite la integración', () => {
    expect(configurado).toBe(false);
  });
}
