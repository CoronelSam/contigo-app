'use strict';

// Cobertura de rutas: las montadas coinciden con la propiedad de endpoints (copia versionada de
// la tabla del README de agentes en endpoints.json), cada ruta exige sesión y permiso salvo las
// listadas aquí, y todas aparecen en OpenAPI con sus respuestas de error.

const fs = require('node:fs');
const { listarRutas, comparar, ESPERADOS_JSON } = require('../../scripts/listar-rutas');
const { generarDocumento, PREFIJO_API, EJEMPLOS_ERROR } = require('../../src/openapi/registro');
const permisosSembrados = require('../../src/db/seeders/data/permisos.json');

const clave = (r) => `${r.metodo} ${r.ruta}`;
const rutas = listarRutas();

/** Sin sesión: salud, documentación y el acceso a la cuenta. */
const PUBLICAS = [
  'GET /health',
  'GET /openapi.json',
  'GET /docs',
  'POST /auth/register',
  'POST /auth/login',
  'POST /auth/refresh',
  'POST /auth/password/forgot',
  'POST /auth/password/reset',
  'POST /auth/correo/verificar',
];

/**
 * Con sesión pero sin un permiso fijo: cerrar la sesión propia, reenviar la verificación propia y
 * abrir un archivo (el servicio exige el permiso según de qué es el archivo).
 */
const SOLO_SESION = ['POST /auth/logout', 'POST /auth/correo/reenviar', 'GET /archivos/:id/url'];

/** Montadas en la raíz, fuera de /api/v1. */
const RAIZ = ['GET /health', 'GET /openapi.json', 'GET /docs'];

test('las rutas montadas coinciden con la propiedad de endpoints, sin repetidas', () => {
  const esperadas = JSON.parse(fs.readFileSync(ESPERADOS_JSON, 'utf8'));
  expect(comparar(rutas, esperadas)).toEqual({
    faltan: [],
    sobran: [],
    duplicadas: [],
    otroModulo: [],
  });
  expect(rutas.length).toBe(esperadas.length);
});

test('cada ruta exige sesión y permiso, salvo las públicas y las de solo sesión', () => {
  expect(
    rutas
      .filter((r) => r.publica)
      .map(clave)
      .sort(),
  ).toEqual([...PUBLICAS].sort());
  expect(
    rutas
      .filter((r) => !r.publica && !r.permisos.length)
      .map(clave)
      .sort(),
  ).toEqual([...SOLO_SESION].sort());
  // Ninguna ruta pública pide un permiso (no podría comprobarlo sin sesión).
  expect(rutas.filter((r) => r.publica && r.permisos.length)).toEqual([]);
});

test('todos los permisos que piden las rutas existen en el seed', () => {
  const codigos = new Set(permisosSembrados.permisos.map((p) => p.codigo));
  const desconocidos = [...new Set(rutas.flatMap((r) => r.permisos))].filter(
    (p) => !codigos.has(p),
  );
  expect(desconocidos).toEqual([]);
});

describe('OpenAPI', () => {
  const doc = generarDocumento();
  const operacion = (r) => {
    const ruta = RAIZ.includes(clave(r)) ? r.ruta : `${PREFIJO_API}${r.ruta}`;
    const camino = ruta.replace(/:([A-Za-z_][A-Za-z0-9_]*)/g, '{$1}');
    return doc.paths[camino]?.[r.metodo.toLowerCase()];
  };
  const deApi = rutas.filter((r) => !RAIZ.includes(clave(r)));

  test('cada ruta de /api/v1 está documentada', () => {
    expect(deApi.filter((r) => !operacion(r)).map(clave)).toEqual([]);
  });

  test('las rutas con sesión documentan 401 y 403, y la seguridad JWT', () => {
    const conSesion = deApi.filter((r) => !r.publica);
    const incompletas = conSesion.filter((r) => {
      const op = operacion(r);
      return !op.responses['401'] || !op.responses['403'] || !op.security?.length;
    });
    expect(incompletas.map(clave)).toEqual([]);
  });

  test('las rutas con parámetros documentan 404 y las que tienen entrada, 400', () => {
    const sin404 = deApi.filter((r) => r.ruta.includes(':') && !operacion(r).responses['404']);
    expect(sin404.map(clave)).toEqual([]);
    const conEntrada = deApi.filter((r) => {
      const op = operacion(r);
      return op.parameters?.length || op.requestBody;
    });
    expect(conEntrada.filter((r) => !operacion(r).responses['400']).map(clave)).toEqual([]);
  });

  test('cada error tiene la forma común { codigo, mensaje, campos }', () => {
    // Un error puede extender el común (el 412 de las secciones trae la versión actual).
    const propiedades = (esquema) => {
      const nombre = esquema?.$ref?.split('/').at(-1);
      const resuelto = nombre ? doc.components.schemas[nombre] : esquema;
      return Object.keys(resuelto?.properties ?? {});
    };
    const malos = [];
    for (const r of deApi) {
      for (const [status, respuesta] of Object.entries(operacion(r).responses)) {
        if (Number(status) < 400) continue;
        const campos = propiedades(respuesta.content?.['application/json']?.schema);
        if (!campos.includes('codigo') || !campos.includes('mensaje')) {
          malos.push(`${clave(r)} ${status}`);
        }
      }
    }
    expect(malos).toEqual([]);
    expect(Object.keys(doc.components.schemas.Error.properties).sort()).toEqual([
      'campos',
      'codigo',
      'mensaje',
    ]);
  });

  test('cada error común trae un ejemplo con su código', () => {
    const sinEjemplo = [];
    for (const r of deApi) {
      for (const [status, respuesta] of Object.entries(operacion(r).responses)) {
        const json = respuesta.content?.['application/json'];
        if (Number(status) < 400 || json?.schema?.$ref !== '#/components/schemas/Error') continue;
        if (json.example?.codigo !== EJEMPLOS_ERROR[status]?.codigo) {
          sinEjemplo.push(`${clave(r)} ${status}`);
        }
      }
    }
    expect(sinEjemplo).toEqual([]);
  });

  test('no documenta rutas que no existen', () => {
    const montadas = new Set(
      rutas.map((r) => {
        const ruta = RAIZ.includes(clave(r)) ? r.ruta : `${PREFIJO_API}${r.ruta}`;
        return `${r.metodo.toLowerCase()} ${ruta.replace(/:([A-Za-z_][A-Za-z0-9_]*)/g, '{$1}')}`;
      }),
    );
    const documentadas = Object.entries(doc.paths).flatMap(([camino, metodos]) =>
      Object.keys(metodos).map((m) => `${m} ${camino}`),
    );
    expect(documentadas.filter((d) => !montadas.has(d))).toEqual([]);
  });
});
