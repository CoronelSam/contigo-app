'use strict';

// Redacción de logs en un recorrido real: con todos los logs en nivel debug (peticiones, servicios
// y trabajos en cola), ningún diagnóstico, nombre ficticio, correo, teléfono, texto del chat,
// contraseña ni token aparece en la salida.

const lineas = [];
jest.mock('../../src/core/logger', () => {
  const real = jest.requireActual('../../src/core/logger');
  const destino = new (require('node:stream').Writable)({
    write(chunk, _codificacion, listo) {
      lineas.push(chunk.toString());
      listo();
    },
  });
  return { ...real, logger: real.crearLogger({ nivel: 'debug', destino }) };
});

const cola = require('../../src/core/cola');
const eventos = require('../../src/core/eventos');
const correo = require('../../src/core/correo');
const { limpiarBase } = require('../helpers/db');
const { api } = require('../helpers/app');
const { plantillaPara } = require('../../src/modules/ocr/__tests__/ayudantes');
const e = require('./ayudantes');

jest.setTimeout(60_000);

const MARCAS = {
  diagnostico: 'DiagnosticoMarcadorLogs',
  nino: 'NinaMarcadorLogs',
  chat: 'MensajeMarcadorLogs',
  contrasena: 'contrasena-marcador-logs-123',
  telefono: '99887766',
};

beforeAll(async () => {
  await limpiarBase();
  cola.vaciar();
  correo.limpiarEnviados();
});
afterAll(() => eventos.esperarEventos());

test('los logs del recorrido no llevan datos personales, clínicos ni credenciales', async () => {
  const correoFamilia = 'familia.marcador.logs@pruebas.test';
  const registro = await api()
    .post('/api/v1/auth/register')
    .send({
      nombres: 'Madre',
      apellidos: 'Marcador Logs',
      telefono: MARCAS.telefono,
      correo: correoFamilia,
      contrasena: MARCAS.contrasena,
      idioma: 'es',
      aceptaTerminos: true,
      terminosVersion: '2026-11',
    })
    .expect(201);
  const familia = { usuario: registro.body.usuario, api: e.cliente(registro.body.accessToken) };
  const coordinador = await e.personal('coordinador');
  const voluntario = await e.personal('voluntario');
  await plantillaPara('radiografias_informes');

  const nino = await familia.api.post(
    '/pacientes',
    { ...e.NINO, nombres: MARCAS.nino },
    { esperado: 201 },
  );
  const { body } = await familia.api.post(
    '/solicitudes',
    { pacienteId: nino.body.id },
    { esperado: 201 },
  );
  const id = body.id;
  await familia.api.put(`/solicitudes/${id}/modalidad`, { modalidad: 'fotos' }, { esperado: 200 });
  await coordinador.api.post(
    `/solicitudes/${id}/asignaciones`,
    { voluntarioId: voluntario.usuario.id },
    { esperado: 201 },
  );
  await familia.api.put(
    `/solicitudes/${id}/secciones/informacion_medica`,
    { datos: { diagnostico: MARCAS.diagnostico } },
    { esperado: 200 },
  );
  // Un error de validación con datos médicos en el cuerpo.
  await familia.api.put(
    `/solicitudes/${id}/secciones/antecedentes_medicos`,
    { datos: { condiciones: MARCAS.diagnostico }, extra: MARCAS.diagnostico },
    { esperado: 400 },
  );

  // Documento con OCR y revisión del voluntario.
  const radiografias = await e.capturar(familia.api, id, 'radiografias_informes', {
    paginas: 2,
  });
  await e.procesarCola();
  const detalle = await voluntario.api.get(`/documentos/${radiografias.id}`, 200);
  const extraccion = await voluntario.api.get(`/extracciones/${detalle.body.extraccion.id}`, 200);
  const campo = extraccion.body.campos.find((c) => c.campo === 'diagnostico');
  await voluntario.api.patch(
    `/extracciones/${extraccion.body.id}/campos/${campo.id}`,
    { valor: MARCAS.diagnostico },
    { esperado: 200 },
  );

  // Chat con push, recuperación de contraseña e inicio de sesión fallido.
  await familia.api.post(
    `/me/dispositivos`,
    { tokenFcm: 'token-fcm-marcador-logs', plataforma: 'android' },
    { esperado: 200 },
  );
  await coordinador.api.post(
    `/solicitudes/${id}/mensajes`,
    { cuerpo: `${MARCAS.chat} sobre ${MARCAS.diagnostico}` },
    { esperado: 201 },
  );
  await familia.api.post(`/solicitudes/${id}/mensajes`, { cuerpo: MARCAS.chat }, { esperado: 201 });
  await api().post('/api/v1/auth/password/forgot').send({ correo: correoFamilia }).expect(202);
  await api()
    .post('/api/v1/auth/login')
    .send({ correo: correoFamilia, contrasena: 'otra-contrasena-incorrecta' })
    .expect(401);
  await e.procesarCola();
  await eventos.esperarEventos();
  await new Promise((r) => setTimeout(r, 50));

  const salida = lineas.join('\n');
  // Se registraron las peticiones, los errores y los trabajos en cola.
  const mensajes = new Set(lineas.map((l) => JSON.parse(l).msg));
  expect([...mensajes]).toEqual(
    expect.arrayContaining(['request completed', 'Error de la petición', 'Push de notificación']),
  );
  expect(salida).toContain('/api/v1/solicitudes');
  const fugas = [
    ...Object.values(MARCAS),
    correoFamilia,
    registro.body.accessToken,
    registro.body.refreshToken,
    familia.usuario.nombres === 'Madre' ? 'Marcador Logs' : familia.usuario.nombres,
    'token-fcm-marcador-logs',
    correo.enviados.at(-1).texto.match(/token=([^\s&]+)/)[1],
  ].filter((m) => salida.includes(m));
  expect(fugas).toEqual([]);
});
