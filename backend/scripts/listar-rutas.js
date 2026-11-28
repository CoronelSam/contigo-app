'use strict';

// Lista las rutas que monta cada módulo y las compara con la propiedad de endpoints esperada.
//
//   node scripts/listar-rutas.js                 lista las rutas por módulo
//   node scripts/listar-rutas.js --comparar      compara con test/integracion/endpoints.json
//   node scripts/listar-rutas.js --comparar <README.md de agentes>
//                                                compara con la tabla "Propiedad de endpoints"
//   node scripts/listar-rutas.js --exportar <README.md>
//                                                regenera test/integracion/endpoints.json
//
// Sale con código 1 si falta una ruta, sobra una o una ruta está en dos módulos.

const fs = require('node:fs');
const path = require('node:path');

const RAIZ = path.resolve(__dirname, '..');
const ESPERADOS_JSON = path.join(RAIZ, 'test', 'integracion', 'endpoints.json');

/** Agente → módulo (AGENTS.md, sección 5). */
const MODULO_DE_AGENTE = Object.freeze({
  '00': 'salud',
  '03': 'auth',
  '04': 'familias',
  '05': 'solicitudes',
  '06': 'documentos',
  '07': 'ocr',
  '08': 'voluntario',
  '09': 'coordinador',
  10: 'ruta',
  11: 'paquetes',
  12: 'comunicacion',
  13: 'admin',
});

const clave = (r) => `${r.metodo} ${r.ruta}`;

/**
 * Rutas de un router de Express, también de los routers anidados con `router.use(sub)`.
 * Un middleware montado en una ruta (por ejemplo `/docs`) se lista como GET.
 * @returns {Array<{ metodo: string, ruta: string, handlers: Function[] }>}
 */
function rutasDeRouter(router, acumulado = []) {
  for (const capa of router.stack) {
    if (capa.route) {
      for (const [metodo, activo] of Object.entries(capa.route.methods)) {
        if (!activo || metodo === '_all') continue;
        acumulado.push({
          metodo: metodo.toUpperCase(),
          ruta: capa.route.path,
          handlers: capa.route.stack.map((c) => c.handle),
        });
      }
    } else if (capa.handle?.stack) {
      rutasDeRouter(capa.handle, acumulado);
    } else if (capa.rawPath && capa.rawPath !== '/') {
      if (!acumulado.some((r) => r.metodo === 'GET' && r.ruta === capa.rawPath)) {
        acumulado.push({ metodo: 'GET', ruta: capa.rawPath, handlers: [capa.handle] });
      }
    }
  }
  return acumulado;
}

/**
 * Todas las rutas por módulo, con lo que exige cada una (sesión y permisos).
 * @returns {Array<{ modulo: string, metodo: string, ruta: string, publica: boolean,
 *   permisos: string[], handlers: Function[] }>}
 */
function listarRutas() {
  require('../src/openapi/zod');
  const { MODULOS } = require('../src/routes');
  const { requiereAuth } = require('../src/core/auth');
  const rutas = [];
  for (const modulo of ['salud', ...MODULOS]) {
    for (const r of rutasDeRouter(require(`../src/modules/${modulo}`))) {
      rutas.push({
        modulo,
        ...r,
        publica: !r.handlers.includes(requiereAuth),
        permisos: r.handlers.flatMap((h) => h.permisos ?? []),
      });
    }
  }
  return rutas;
}

/** Lee la tabla "Propiedad de endpoints" del README de agentes. */
function leerTablaReadme(archivo) {
  const texto = fs.readFileSync(archivo, 'utf8');
  const inicio = texto.indexOf('## Propiedad de endpoints');
  if (inicio < 0) throw new Error(`No encontré "## Propiedad de endpoints" en ${archivo}`);
  const fin = texto.indexOf('\n## ', inicio + 5);
  const seccion = texto.slice(inicio, fin < 0 ? undefined : fin);
  const esperados = [];
  for (const linea of seccion.split('\n')) {
    const celdas = linea.split('|').map((c) => c.trim());
    const agente = celdas[1];
    if (!/^\d{2}$/.test(agente ?? '')) continue;
    const modulo = MODULO_DE_AGENTE[agente];
    if (!modulo) throw new Error(`Agente sin módulo: ${agente}`);
    for (const parte of celdas[2].split('·')) {
      // "`GET /x`", "`GET` y `POST /x`", "`POST /x`*"
      const limpio = parte.replace(/`/g, '').replace(/\*/g, '').trim();
      const m = limpio.match(/^((?:[A-Z]+\s+y\s+)*[A-Z]+)\s+(\/\S*)$/);
      if (!m) throw new Error(`No entiendo "${parte.trim()}" (agente ${agente})`);
      for (const metodo of m[1].split(/\s+y\s+/)) {
        esperados.push({ modulo, metodo, ruta: m[2] });
      }
    }
  }
  return esperados;
}

/**
 * Diferencias entre las rutas montadas y las esperadas.
 * @param {Array<{ modulo: string, metodo: string, ruta: string }>} montadas
 * @param {Array<{ modulo: string, metodo: string, ruta: string }>} esperadas
 */
function comparar(montadas, esperadas) {
  const porClave = new Map();
  for (const r of montadas) {
    porClave.set(clave(r), [...(porClave.get(clave(r)) ?? []), r.modulo]);
  }
  const esperadasPorClave = new Map(esperadas.map((r) => [clave(r), r.modulo]));
  const duplicadas = [...porClave].filter(([, mods]) => mods.length > 1);
  const faltan = esperadas.filter((r) => !porClave.has(clave(r)));
  const sobran = montadas.filter((r) => !esperadasPorClave.has(clave(r)));
  const otroModulo = montadas.filter(
    (r) => esperadasPorClave.has(clave(r)) && esperadasPorClave.get(clave(r)) !== r.modulo,
  );
  return {
    faltan: faltan.map(clave),
    sobran: sobran.map((r) => `${clave(r)} (${r.modulo})`),
    duplicadas: duplicadas.map(([k, mods]) => `${k} (${mods.join(', ')})`),
    otroModulo: otroModulo.map(
      (r) => `${clave(r)} está en ${r.modulo}; se esperaba en ${esperadasPorClave.get(clave(r))}`,
    ),
  };
}

const sinDiferencias = (d) => Object.values(d).every((lista) => lista.length === 0);

function main(argv) {
  const rutas = listarRutas();
  const [opcion, archivo] = argv;

  if (opcion === '--exportar') {
    if (!archivo) throw new Error('Uso: --exportar <README.md de agentes>');
    const esperados = leerTablaReadme(archivo).sort((a, b) => clave(a).localeCompare(clave(b)));
    fs.mkdirSync(path.dirname(ESPERADOS_JSON), { recursive: true });
    fs.writeFileSync(ESPERADOS_JSON, `${JSON.stringify(esperados, null, 2)}\n`);
    console.log(`${esperados.length} endpoints en ${path.relative(RAIZ, ESPERADOS_JSON)}`);
    return 0;
  }

  if (opcion === '--comparar') {
    const esperados = archivo
      ? leerTablaReadme(archivo)
      : JSON.parse(fs.readFileSync(ESPERADOS_JSON, 'utf8'));
    const d = comparar(rutas, esperados);
    for (const [tipo, lista] of Object.entries(d)) {
      for (const linea of lista) console.log(`${tipo}: ${linea}`);
    }
    console.log(
      sinDiferencias(d)
        ? `Sin diferencias: ${rutas.length} rutas montadas, ${esperados.length} esperadas.`
        : 'Hay diferencias.',
    );
    return sinDiferencias(d) ? 0 : 1;
  }

  for (const r of rutas) {
    const acceso = r.publica ? 'pública' : r.permisos.join(', ') || 'solo sesión';
    console.log(`${r.modulo.padEnd(13)} ${r.metodo.padEnd(6)} ${r.ruta}  [${acceso}]`);
  }
  console.log(`${rutas.length} rutas`);
  return 0;
}

if (require.main === module) {
  try {
    process.exitCode = main(process.argv.slice(2));
  } catch (err) {
    console.error(err.message);
    process.exitCode = 1;
  }
}

module.exports = { listarRutas, leerTablaReadme, comparar, sinDiferencias, ESPERADOS_JSON };
