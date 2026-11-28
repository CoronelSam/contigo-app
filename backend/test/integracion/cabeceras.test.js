'use strict';

// Endurecimiento HTTP: cabeceras de helmet, CORS cerrado por defecto, errores sin detalles
// internos y URL firmadas de corta duración.

const { api } = require('../helpers/app');
const { config } = require('../../src/config/env');

test('helmet: cabeceras de seguridad y sin X-Powered-By', async () => {
  const res = await api().get('/health');
  expect(res.headers['x-powered-by']).toBeUndefined();
  expect(res.headers['x-content-type-options']).toBe('nosniff');
  expect(res.headers['strict-transport-security']).toMatch(/max-age=\d+/);
  expect(res.headers['content-security-policy']).toMatch(/default-src 'self'/);
  expect(res.headers['x-frame-options']).toBe('SAMEORIGIN');
  expect(res.headers['referrer-policy']).toBe('no-referrer');
});

test('CORS cerrado: un origen que no está en CORS_ORIGENES no recibe permiso', async () => {
  expect(config().http.corsOrigenes).toEqual([]);
  const res = await api()
    .options('/api/v1/auth/login')
    .set('Origin', 'https://sitio-ajeno.test')
    .set('Access-Control-Request-Method', 'POST');
  expect(res.headers['access-control-allow-origin']).toBeUndefined();
  const get = await api().get('/health').set('Origin', 'https://sitio-ajeno.test');
  expect(get.headers['access-control-allow-origin']).toBeUndefined();
});

test('una ruta inexistente o un JSON roto no revelan detalles internos', async () => {
  const noExiste = await api().get('/api/v1/no-existe').expect(404);
  expect(noExiste.body).toEqual({ codigo: 'RUTA_NO_ENCONTRADA', mensaje: expect.any(String) });
  const roto = await api()
    .post('/api/v1/auth/login')
    .set('Content-Type', 'application/json')
    .send('{"correo": ');
  expect(roto.status).toBe(400);
  expect(JSON.stringify(roto.body)).not.toMatch(/at |stack|node_modules|SyntaxError/);
});

test('las URL firmadas duran 5 minutos por defecto', () => {
  expect(config().almacenamiento.urlFirmadaSegundos).toBe(300);
});
