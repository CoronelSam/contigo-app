'use strict';

// Matriz de seguridad generada desde los routers: cada ruta con sesión se llama sin token, con los
// 4 roles, con una familia ajena al caso y con un voluntario no asignado.
//
// Lo esperado sale de los permisos que exige cada ruta (scripts/listar-rutas.js) y de los
// permisos sembrados por rol:
// - sin token → 401;
// - rol sin el permiso → 403;
// - con el permiso pero sin relación con el recurso → 404 (no revela que existe);
// - con el permiso y la relación → nunca 401 ni 403.
// Ninguna llamada puede dar 5xx. Los cuerpos son válidos para que la validación no tape el
// control de acceso: una respuesta 400 a alguien sin relación también cuenta como fuga.

const crypto = require('node:crypto');
const sharp = require('sharp');
const db = require('../../src/models');
const f = require('../factories');
const { limpiarBase } = require('../helpers/db');
const { api } = require('../helpers/app');
const { tokenPara } = require('../helpers/auth');
const { listarRutas } = require('../../scripts/listar-rutas');
const sembrados = require('../../src/db/seeders/data/permisos.json');

jest.setTimeout(120_000);

const PERMISOS = Object.fromEntries(
  ['familia', 'voluntario', 'coordinador', 'administrador'].map((rol) => [
    rol,
    new Set(sembrados.permisos.filter((p) => p.roles.includes(rol)).map((p) => p.codigo)),
  ]),
);

/** Actor → rol. */
const ACTORES = Object.freeze({
  familia: 'familia',
  familiaAjena: 'familia',
  voluntario: 'voluntario',
  voluntarioNoAsignado: 'voluntario',
  coordinador: 'coordinador',
  administrador: 'administrador',
});

/** Quién tiene relación con cada tipo de recurso (además de tener el permiso). */
const RELACIONADOS = Object.freeze({
  caso: ['familia', 'voluntario', 'coordinador'],
  paciente: ['familia', 'coordinador'],
  propia: ['familia'],
});

const ALCANCE_POR_PREFIJO = Object.freeze({
  solicitudes: 'caso',
  documentos: 'caso',
  extracciones: 'caso',
  archivos: 'caso',
  paquetes: 'caso',
  asignaciones: 'caso',
  'derivaciones-locales': 'caso',
  pacientes: 'paciente',
  tutores: 'paciente',
  notificaciones: 'propia',
});

/** Rutas cuyo recurso va en el cuerpo y no en la ruta. */
const ALCANCE_ESPECIAL = Object.freeze({
  'POST /solicitudes': 'paciente',
  'POST /consentimientos/textos/:id/abierto': 'caso',
});

/**
 * Rutas que el servicio limita a ciertos roles aunque el permiso de la ruta lo tengan más roles.
 * El 403 llega antes de buscar el recurso, así que no revela si existe.
 */
const ROLES_DEL_SERVICIO = Object.freeze({
  'GET /me/resumen': ['familia'],
  'POST /pacientes': ['familia'],
  'GET /solicitudes/:id/seguimiento': ['familia', 'coordinador'],
  'GET /solicitudes/:id/ruta': ['familia'],
  'POST /solicitudes/:id/correcciones': ['coordinador'],
});

/** Rutas que no se llaman con sesión: cerrarían la sesión del actor. */
const SOLO_SIN_TOKEN = new Set(['POST /auth/logout']);

const clave = (r) => `${r.metodo} ${r.ruta}`;
const prefijo = (ruta) => ruta.split('/')[1];

function alcanceDe(r) {
  if (ALCANCE_ESPECIAL[clave(r)]) return ALCANCE_ESPECIAL[clave(r)];
  if (!r.ruta.includes(':')) return null;
  return ALCANCE_POR_PREFIJO[prefijo(r.ruta)] ?? null;
}

/** Lo esperado para un actor: [código] exacto, o null si debe pasar el control de acceso. */
function esperado(r, actor) {
  if (actor === 'anonimo') return 401;
  const permitido = r.permisos.every((p) => PERMISOS[ACTORES[actor]].has(p));
  if (!permitido) return 403;
  const soloRoles = ROLES_DEL_SERVICIO[clave(r)];
  if (soloRoles && !soloRoles.includes(ACTORES[actor])) return 403;
  const alcance = alcanceDe(r);
  if (alcance && !RELACIONADOS[alcance].includes(actor)) return 404;
  // GET /archivos/:id/url no tiene permiso fijo: el administrador nunca abre archivos clínicos.
  if (r.ruta === '/archivos/:id/url' && actor === 'administrador') return 404;
  return null;
}

let ctx;
let tokens;
let png;

function valorParametro(ruta, nombre) {
  const valores = {
    tutorId: ctx.tutor.id,
    pid: ctx.pagina.id,
    campoId: ctx.campo.id,
    seccion: 'informacion_medica',
    tipo: prefijo(ruta) === 'catalogos' ? 'parentesco' : 'marketing',
    n: '1',
    version: '1',
    clave: 'ocr.umbral_confianza',
  };
  if (nombre !== 'id') return valores[nombre];
  const porPrefijo = {
    solicitudes: ctx.solicitud.id,
    pacientes: ctx.paciente.id,
    tutores: ctx.tutor.id,
    documentos: ctx.documento.id,
    extracciones: ctx.extraccion.id,
    archivos: ctx.pagina.archivoId,
    paquetes: ctx.paquete.id,
    asignaciones: ctx.asignacion.id,
    'derivaciones-locales': ctx.derivacion.id,
    notificaciones: ctx.notificacion.id,
    consentimientos: ctx.texto.id,
    catalogos: '08',
    'tipos-documento': ctx.tipoRadiografias,
  };
  return porPrefijo[prefijo(ruta)] ?? crypto.randomUUID();
}

const rellenar = (ruta) =>
  ruta.replace(/:([A-Za-z]+)/g, (_, nombre) => valorParametro(ruta, nombre));

/** Cuerpos válidos para cada ruta con entrada (fuera de /admin, que solo usa el administrador). */
function cuerpos() {
  const hoy = new Date().toISOString().slice(0, 10);
  const enUnaSemana = new Date(Date.now() + 7 * 864e5).toISOString().slice(0, 10);
  return {
    'POST /auth/correo/reenviar': {},
    'PATCH /me': { nombres: 'Nombre Ficticio' },
    'PATCH /me/password': { actual: 'no-es-la-actual-1234', nueva: 'otra-contrasena-ficticia' },
    'PUT /me/preferencias': { push: { mensajes: true } },
    'POST /me/dispositivos': () => ({
      tokenFcm: `token-matriz-${crypto.randomUUID()}`,
      plataforma: 'android',
    }),
    'POST /pacientes': {
      nombres: 'Niña Matriz',
      apellidoPaterno: 'Ficticia',
      fechaNacimiento: '2018-05-10',
      sexo: 'femenino',
      departamentoCodigo: '08',
      municipioCodigo: '0801',
    },
    'PATCH /pacientes/:id': { direccion: 'Dirección ficticia' },
    'PUT /pacientes/:id/foto': { archivo: 'foto' },
    'POST /pacientes/:id/tutores': {
      nombres: 'Tía',
      apellidos: 'Ficticia',
      parentesco: 'tia',
      esResponsableLegal: false,
    },
    'PATCH /tutores/:id': { nombres: 'Tutor Ficticio' },
    'POST /solicitudes': { pacienteId: ctx.paciente.id },
    'PUT /solicitudes/:id/modalidad': { modalidad: 'app' },
    'PUT /solicitudes/:id/secciones/:seccion': { datos: {} },
    'PUT /solicitudes/:id/profesional-salud': { nombre: 'Doctora Ficticia' },
    'POST /consentimientos/textos/:id/abierto': { solicitudId: ctx.solicitud.id },
    'PUT /solicitudes/:id/consentimientos/:tipo': { decision: 'acepta', textoId: ctx.texto.id },
    'POST /solicitudes/:id/documentos': { tipoDocumentoId: ctx.tipoRadiografias },
    'POST /documentos/:id/paginas': { archivo: 'archivo' },
    'PUT /documentos/:id/paginas/orden': { paginas: [ctx.pagina.id] },
    'POST /documentos/:id/finalizar': { paginasDeclaradas: 1 },
    'POST /documentos/:id/rechazar': { motivo: 'otro', observaciones: 'Motivo ficticio' },
    'POST /documentos/:id/correcciones': { motivo: 'imagen_borrosa' },
    'POST /solicitudes/:id/correcciones': {
      seccion: 'informacion_medica',
      motivo: 'otro',
      observaciones: 'Motivo ficticio',
    },
    'PATCH /extracciones/:id/campos/:campoId': { valor: 'Valor ficticio' },
    'POST /extracciones/:id/campos/confirmar': { campoIds: [ctx.campo.id] },
    'POST /solicitudes/:id/asignaciones': { voluntarioId: ctx.voluntarioNoAsignado.id },
    'PATCH /asignaciones/:id': { notas: 'Nota ficticia' },
    'POST /solicitudes/:id/confirmar-completo': {},
    'POST /solicitudes/:id/evaluaciones': {
      rutaDecidida: 'HONDURAS',
      justificacion: 'Justificación ficticia de prueba',
      evaluadorNombre: 'Evaluador Ficticio',
      evaluadorCargo: 'Cargo ficticio',
      tipoDictamen: 'medico_evaluador',
      fechaDictamen: hoy,
    },
    'POST /solicitudes/:id/reabrir-evaluacion': { motivo: 'Motivo ficticio de reapertura' },
    'POST /solicitudes/:id/derivaciones-locales': {
      proveedorId: ctx.proveedor.id,
      especialidad: 'ortopedia_pediatrica',
      fechaCita: enUnaSemana,
    },
    'PATCH /derivaciones-locales/:id': { observaciones: 'Observación ficticia' },
    'POST /solicitudes/:id/paquetes': { tipo: 'borrador' },
    'POST /paquetes/:id/enlace': { confirmoRevision: true },
    'POST /solicitudes/:id/envios': {
      paqueteId: ctx.paquete.id,
      destino: 'INTERNACIONAL',
      fecha: hoy,
      metodo: 'correo',
    },
    'POST /solicitudes/:id/respuestas': { fecha: hoy, resultado: 'informacion_adicional' },
    'POST /solicitudes/:id/mensajes': { cuerpo: 'Mensaje ficticio de la matriz' },
    'POST /solicitudes/:id/mensajes/leidos': { hastaId: ctx.mensaje.id },
  };
}

async function llamar(r, actor) {
  const metodo = r.metodo.toLowerCase();
  const ruta = rellenar(r.ruta);
  let req = api()[metodo](`/api/v1${ruta}`).set('Idempotency-Key', crypto.randomUUID());
  if (r.ruta === '/solicitudes/:id/secciones/:seccion') req = req.set('If-Match', '"v1"');
  if (actor !== 'anonimo') req = req.set('Authorization', `Bearer ${tokens[actor]}`);
  let cuerpo = cuerpos()[clave(r)];
  if (typeof cuerpo === 'function') cuerpo = cuerpo();
  if (cuerpo?.archivo && Object.keys(cuerpo).length === 1) {
    return req.attach(cuerpo.archivo, png, 'pagina.png');
  }
  return metodo === 'get' || metodo === 'delete' ? req : req.send(cuerpo ?? {});
}

let rutas;

beforeAll(async () => {
  await limpiarBase();
  png = await sharp({ create: { width: 24, height: 24, channels: 3, background: '#90a4ae' } })
    .png()
    .toBuffer();

  const familia = await f.crearFamilia();
  const familiaAjena = await f.crearFamilia();
  const voluntario = await f.crearUsuario({ rol: 'voluntario' });
  const voluntarioNoAsignado = await f.crearUsuario({ rol: 'voluntario' });
  const coordinador = await f.crearUsuario({ rol: 'coordinador' });
  const administrador = await f.crearUsuario({ rol: 'administrador' });

  const solicitud = await f.crearSolicitud({ paciente: familia.paciente, estado: 'EN_REVISION' });
  const documento = await f.crearDocumento({ solicitud, tipo: 'fotos_condicion' });
  const pagina = await db.DocumentoPagina.findOne({ where: { documentoId: documento.id } });
  const extraccion = await f.crearExtraccion({ documento });
  const campo = await db.CampoExtraido.findOne({ where: { extraccionId: extraccion.id } });
  const proveedor = await f.crearProveedorLocal();
  ctx = {
    familia,
    paciente: familia.paciente,
    tutor: familia.tutor,
    solicitud,
    documento,
    pagina,
    extraccion,
    campo,
    proveedor,
    voluntarioNoAsignado,
    paquete: await f.crearPaquetePdf({ solicitud }),
    asignacion: await f.crearAsignacion({ solicitud, voluntario }),
    derivacion: await f.crearDerivacion({ solicitud, proveedor }),
    mensaje: await f.crearMensaje({ solicitud, autor: familia.usuario }),
    notificacion: await f.crearNotificacion({ usuario: familia.usuario }),
    texto: await db.TextoConsentimiento.findOne({ where: { tipo: 'marketing', idioma: 'es' } }),
    tipoRadiografias: await f.idTipoDocumento('radiografias_informes'),
  };
  tokens = {
    familia: await tokenPara(familia.usuario),
    familiaAjena: await tokenPara(familiaAjena.usuario),
    voluntario: await tokenPara(voluntario),
    voluntarioNoAsignado: await tokenPara(voluntarioNoAsignado),
    coordinador: await tokenPara(coordinador),
    administrador: await tokenPara(administrador),
  };
  rutas = listarRutas().filter((r) => !r.publica && r.modulo !== 'salud');
});

test('sin token, sin permiso o sin relación con el caso: 401, 403 o 404 exactos', async () => {
  const fugas = [];
  for (const r of rutas) {
    for (const actor of ['anonimo', ...Object.keys(ACTORES)]) {
      const codigo = esperado(r, actor);
      if (codigo === null || (actor !== 'anonimo' && SOLO_SIN_TOKEN.has(clave(r)))) continue;
      const res = await llamar(r, actor);
      if (res.status !== codigo) {
        fugas.push(
          `${clave(r)} · ${actor}: ${res.status} ${res.body?.codigo ?? ''} (esperado ${codigo})`,
        );
      }
    }
  }
  expect(fugas).toEqual([]);
});

test('con el permiso y la relación: nunca 401 ni 403; ninguna llamada da 5xx', async () => {
  const problemas = [];
  // Las que borran van al final para no quitarles el recurso a las demás.
  const orden = [...rutas].sort((a, b) => (a.metodo === 'DELETE') - (b.metodo === 'DELETE'));
  for (const r of orden) {
    if (SOLO_SIN_TOKEN.has(clave(r))) continue;
    for (const actor of Object.keys(ACTORES)) {
      if (esperado(r, actor) !== null) continue;
      const res = await llamar(r, actor);
      if ([401, 403].includes(res.status) || res.status >= 500) {
        problemas.push(`${clave(r)} · ${actor}: ${res.status} ${res.body?.codigo ?? ''}`);
      }
    }
  }
  expect(problemas).toEqual([]);
});

test('la matriz cubre todas las rutas con sesión', () => {
  const sinRelacion = rutas.filter((r) => alcanceDe(r));
  expect(rutas.length).toBeGreaterThan(100);
  // Cada ruta con un recurso del caso en la ruta o el cuerpo tiene alcance asignado.
  const conRecurso = rutas.filter(
    (r) =>
      r.ruta.includes(':') && !['catalogos', 'tipos-documento', 'admin'].includes(prefijo(r.ruta)),
  );
  const sinAlcance = conRecurso.filter(
    (r) => !alcanceDe(r) && clave(r) !== 'POST /consentimientos/textos/:id/abierto',
  );
  expect(sinAlcance.map(clave)).toEqual([]);
  expect(sinRelacion.length).toBeGreaterThan(50);
});
