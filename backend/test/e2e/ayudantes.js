'use strict';

// Ayudantes de los recorridos de punta a punta: la API real, la cola en modo síncrono y los
// adaptadores simulados (OCR, push y correo). Todos los datos son ficticios.

const crypto = require('node:crypto');
const sharp = require('sharp');
const db = require('../../src/models');
const f = require('../factories');
const cola = require('../../src/core/cola');
const { api } = require('../helpers/app');
const { tokenPara } = require('../helpers/auth');

/**
 * Cliente de la API con el token de un usuario. Cada POST, PUT y PATCH lleva una
 * Idempotency-Key nueva salvo que se pase `clave`.
 * @param {string} token
 */
/** Espera el código y, si no llega, falla mostrando el cuerpo del error. */
async function esperar(req, esperado, descripcion) {
  const res = await req;
  if (esperado && res.status !== esperado) {
    throw new Error(
      `${descripcion}: se esperaba ${esperado} y llegó ${res.status} ${JSON.stringify(res.body)}`,
    );
  }
  return res;
}

function cliente(token) {
  const con = (req) => req.set('Authorization', `Bearer ${token}`);
  const conCuerpo =
    (metodo) =>
    (ruta, cuerpo, { clave = crypto.randomUUID(), ifMatch, esperado } = {}) => {
      let req = con(api()[metodo](`/api/v1${ruta}`)).set('Idempotency-Key', clave);
      if (ifMatch) req = req.set('If-Match', ifMatch);
      return esperar(req.send(cuerpo ?? {}), esperado, `${metodo.toUpperCase()} ${ruta}`);
    };
  return {
    token,
    get: (ruta, esperado) => esperar(con(api().get(`/api/v1${ruta}`)), esperado, `GET ${ruta}`),
    post: conCuerpo('post'),
    put: conCuerpo('put'),
    patch: conCuerpo('patch'),
    delete: (ruta, esperado) =>
      esperar(con(api().delete(`/api/v1${ruta}`)), esperado, `DELETE ${ruta}`),
    /** Sube una imagen como página de un documento. */
    pagina: (documentoId, buffer, { clave = crypto.randomUUID(), esperado = 201 } = {}) =>
      esperar(
        con(api().post(`/api/v1/documentos/${documentoId}/paginas`))
          .set('Idempotency-Key', clave)
          .attach('archivo', buffer, 'pagina.png'),
        esperado,
        `POST /documentos/${documentoId}/paginas`,
      ),
  };
}

/** Usuario del personal con su cliente. */
async function personal(rol, datos = {}) {
  const usuario = await f.crearUsuario({ rol, ...datos });
  return { usuario, api: cliente(await tokenPara(usuario)) };
}

/** Familia registrada por la API (registro → sesión). */
async function registrarFamilia(n = 1) {
  const res = await api()
    .post('/api/v1/auth/register')
    .send({
      nombres: `Familia ${n}`,
      apellidos: 'Recorrido Ficticio',
      telefono: '9999-0000',
      correo: `familia.recorrido${n}.${crypto.randomUUID().slice(0, 8)}@pruebas.test`,
      contrasena: 'una-contrasena-ficticia-larga',
      idioma: 'es',
      aceptaTerminos: true,
      terminosVersion: '2026-11',
    })
    .expect(201);
  return { usuario: res.body.usuario, api: cliente(res.body.accessToken) };
}

/** Imagen PNG distinta para cada `n` (una "foto" de documento). */
const imagen = (n = 1) =>
  sharp({
    create: {
      width: 48,
      height: 64,
      channels: 3,
      background: { r: (n * 47) % 256, g: (n * 89) % 256, b: (n * 31) % 256 },
    },
  })
    .png()
    .toBuffer();

const idTipo = (codigo) => f.idTipoDocumento(codigo);

/**
 * Captura un documento por la API: lo crea, sube `paginas` imágenes y lo finaliza.
 * @returns {Promise<object>} El documento finalizado.
 */
async function capturar(cliente_, solicitudId, tipo, { paginas = 1, semilla = 1 } = {}) {
  const creado = await cliente_.post(
    `/solicitudes/${solicitudId}/documentos`,
    { tipoDocumentoId: await idTipo(tipo) },
    { esperado: 201 },
  );
  for (let i = 0; i < paginas; i += 1) {
    await cliente_.pagina(creado.body.id, await imagen(semilla * 10 + i));
  }
  const final = await cliente_.post(
    `/documentos/${creado.body.id}/finalizar`,
    { paginasDeclaradas: paginas },
    { esperado: 200 },
  );
  return final.body;
}

/** Corre los trabajos en cola (OCR, push, correo, paquete) hasta que no quede ninguno. */
async function procesarCola() {
  for (let i = 0; i < 10 && cola.pendientes().length; i += 1) {
    await cola.procesarPendientes();
  }
}

/** Estados de la solicitud en el orden del historial. */
async function historial(solicitudId) {
  const filas = await db.HistorialEstado.findAll({
    where: { solicitudId },
    order: [
      ['createdAt', 'ASC'],
      ['id', 'ASC'],
    ],
  });
  return filas.map((h) => h.estadoNuevo);
}

/** Tipos de notificación de un usuario, de la más antigua a la más reciente. */
async function tiposNotificados(usuarioId) {
  const filas = await db.Notificacion.findAll({
    where: { usuarioId },
    order: [
      ['createdAt', 'ASC'],
      ['id', 'ASC'],
    ],
  });
  return filas.map((n) => n.tipo);
}

/** Acciones de la bitácora del caso. */
async function acciones(solicitudId) {
  const filas = await db.Bitacora.findAll({
    where: { solicitudId },
    order: [['createdAt', 'ASC']],
  });
  return filas.map((b) => b.accion);
}

const hoyLocal = () => new Date().toLocaleDateString('en-CA', { timeZone: 'America/Tegucigalpa' });
const enDias = (n) =>
  new Date(Date.now() + n * 864e5).toLocaleDateString('en-CA', {
    timeZone: 'America/Tegucigalpa',
  });

const NINO = Object.freeze({
  nombres: 'Niña Recorrido',
  apellidoPaterno: 'Ficticia',
  apellidoMaterno: 'Prueba',
  fechaNacimiento: '2018-04-12',
  sexo: 'femenino',
  departamentoCodigo: '08',
  municipioCodigo: '0801',
  direccion: 'Colonia ficticia, casa de prueba',
});

/** Registra a la niña y marca a la cuenta como su responsable legal. */
async function ninoConResponsable(familia) {
  const nino = await familia.api.post('/pacientes', NINO, { esperado: 201 });
  await familia.api.post(
    `/pacientes/${nino.body.id}/tutores`,
    {
      esLaCuentaActual: true,
      nombres: familia.usuario.nombres,
      apellidos: familia.usuario.apellidos,
      parentesco: 'madre',
      esResponsableLegal: true,
      confirmoResponsableLegal: true,
    },
    { esperado: 201 },
  );
  return nino.body;
}

/**
 * Guarda una sección con el ETag vigente (sin If-Match si todavía no tiene versión).
 * @returns {Promise<object>} La respuesta.
 */
async function guardarSeccion(cliente_, solicitudId, seccion, datos, esperado = 200) {
  const actual = await cliente_.get(`/solicitudes/${solicitudId}/secciones/${seccion}`, 200);
  return cliente_.put(
    `/solicitudes/${solicitudId}/secciones/${seccion}`,
    { datos },
    { ifMatch: actual.headers.etag, esperado },
  );
}

/** Requisitos obligatorios de la etapa que todavía falta capturar (sin contar los cubiertos). */
async function pendientesDeCaptura(cliente_, solicitudId) {
  const { body } = await cliente_.get(`/solicitudes/${solicitudId}/documentos`, 200);
  return body.requisitos.filter(
    (r) =>
      r.obligatorio &&
      !r.cumplido &&
      !r.cubiertoPorFormulario &&
      ['FALTA', 'RECHAZADO'].includes(r.estado),
  );
}

/** Captura todos los requisitos obligatorios pendientes; devuelve los documentos. */
async function capturarPendientes(cliente_, solicitudId, semilla = 50) {
  const capturados = [];
  for (const [i, r] of (await pendientesDeCaptura(cliente_, solicitudId)).entries()) {
    capturados.push(
      await capturar(cliente_, solicitudId, r.tipoDocumento.codigo, { semilla: semilla + i }),
    );
  }
  return capturados;
}

/** El coordinador valida todos los documentos capturados de la solicitud. */
async function validarCapturados(coordinador, solicitudId) {
  const { body } = await coordinador.get(`/solicitudes/${solicitudId}/documentos`, 200);
  for (const r of body.requisitos.filter((x) => x.documento?.estado === 'CAPTURADO')) {
    await coordinador.post(`/documentos/${r.documento.id}/validar`, {}, { esperado: 200 });
  }
}

/** Abre el texto vigente de un consentimiento y decide. */
async function decidirConsentimiento(familia, solicitudId, tipo, decision) {
  const { body: textos } = await familia.get('/consentimientos/textos', 200);
  const texto = textos.find((t) => t.tipo === tipo);
  await familia.post(
    `/consentimientos/textos/${texto.id}/abierto`,
    { solicitudId },
    { esperado: 200 },
  );
  return familia.put(
    `/solicitudes/${solicitudId}/consentimientos/${tipo}`,
    { decision, textoId: texto.id },
    { esperado: 200 },
  );
}

/** Pide un paquete y corre la cola hasta que queda listo. */
async function generarPaquete(coordinador, solicitudId, tipo) {
  const pedido = await coordinador.post(
    `/solicitudes/${solicitudId}/paquetes`,
    { tipo },
    { esperado: 202 },
  );
  await procesarCola();
  const { body } = await coordinador.get(`/paquetes/${pedido.body.id}`, 200);
  if (body.estado !== 'listo')
    throw new Error(`Paquete ${tipo} en ${body.estado}: ${JSON.stringify(body)}`);
  return body;
}

const EVALUACION = (ruta) => ({
  rutaDecidida: ruta,
  justificacion: `Dictamen ficticio: ruta ${ruta} (prueba).`,
  evaluadorNombre: 'Médico Evaluador Ficticio',
  evaluadorCargo: 'Comité médico (prueba)',
  tipoDictamen: 'comite_medico',
  fechaDictamen: hoyLocal(),
});

/**
 * Lleva por la API una solicitud nueva (modalidad app) hasta EN_EVALUACION: secciones de la
 * evaluación, profesional con certificación, documentos, envío, validación y confirmación.
 * @param {{ api: object }} familia
 * @param {{ api: object }} coordinador
 * @param {object} datosSecciones `COMPLETAS` de las pruebas de solicitudes.
 * @returns {Promise<{ id: string, nino: object }>}
 */
async function hastaEvaluacion(familia, coordinador, datosSecciones) {
  const nino = await ninoConResponsable(familia);
  const { body } = await familia.api.post(
    '/solicitudes',
    { pacienteId: nino.id },
    { esperado: 201 },
  );
  const id = body.id;
  await familia.api.put(`/solicitudes/${id}/modalidad`, { modalidad: 'app' }, { esperado: 200 });
  for (const [seccion, datos] of Object.entries(datosSecciones)) {
    await guardarSeccion(familia.api, id, seccion, datos);
  }
  const certificacion = await capturar(familia.api, id, 'certificacion_medica', { semilla: 3 });
  await capturar(familia.api, id, 'fotos_condicion', { semilla: 1 });
  await capturar(familia.api, id, 'radiografias_informes', { semilla: 2 });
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
  await familia.api.post(`/solicitudes/${id}/enviar`, {}, { esperado: 200 });
  await validarCapturados(coordinador.api, id);
  await coordinador.api.post(`/solicitudes/${id}/confirmar-completo`, {}, { esperado: 200 });
  return { id, nino };
}

module.exports = {
  hastaEvaluacion,
  guardarSeccion,
  pendientesDeCaptura,
  capturarPendientes,
  validarCapturados,
  decidirConsentimiento,
  generarPaquete,
  EVALUACION,
  cliente,
  esperar,
  personal,
  registrarFamilia,
  imagen,
  idTipo,
  capturar,
  procesarCola,
  historial,
  tiposNotificados,
  acciones,
  hoyLocal,
  enDias,
  NINO,
  ninoConResponsable,
};
