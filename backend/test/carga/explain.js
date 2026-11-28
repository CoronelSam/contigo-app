'use strict';

// Carga de rendimiento (solo pruebas): siembra 10 000 solicitudes ficticias en la base de PRUEBAS,
// llama a los servicios del tablero, la búsqueda por nombre, la bandeja de notificaciones y los
// reportes, y corre EXPLAIN ANALYZE de cada consulta que hacen. Al terminar deja la base limpia.
//
//   node test/carga/explain.js [solicitudes]
//
// Nunca toca la base de desarrollo: fuerza NODE_ENV=test (DATABASE_URL_TEST).

process.env.NODE_ENV = 'test';
require('../setup-env');

const { sequelize } = require('../../src/models');
const { limpiarBase } = require('../helpers/db');
const f = require('../factories');
const { tablero } = require('../../src/modules/coordinador/tablero.service');
const notificaciones = require('../../src/modules/comunicacion/notificaciones.service');
const { reportes } = require('../../src/modules/admin/reportes.service');

const N = Number(process.argv[2] ?? 10_000);
const NOMBRES = [
  'Lucía',
  'Mateo',
  'Valeria',
  'Santiago',
  'Camila',
  'Sebastián',
  'Isabella',
  'Matías',
  'Sofía',
  'Diego',
  'Daniela',
  'Gabriel',
  'Mariana',
  'Samuel',
  'Ana',
  'José',
  'Emma',
  'Daniel',
  'Victoria',
  'Andrés',
];
const APELLIDOS = [
  'Ficticio',
  'Prueba',
  'Ejemplo',
  'Simulado',
  'Demostración',
  'Muestra',
  'Ensayo',
  'Modelo',
  'Patrón',
  'Borrador',
  'Maqueta',
  'Boceto',
  'Esbozo',
  'Plantilla',
  'Copia',
  'Réplica',
  'Facsímil',
  'Prototipo',
  'Piloto',
  'Testigo',
];
const ESTADOS = [
  'BORRADOR',
  'CAPTURA',
  'EN_REVISION',
  'INFO_ADICIONAL',
  'EN_EVALUACION',
  'PAQUETE_EXTERIOR',
  'COMPLETA',
  'ENVIADA',
  'ACEPTADA',
  'DENEGADA',
  'DERIVADA_HN',
  'ATENDIDA_HN',
];

async function sembrar() {
  const familia = await f.crearUsuario({ rol: 'familia' });
  const coordinador = await f.crearUsuario({ rol: 'coordinador' });
  const r = { n: N, nombres: NOMBRES, apellidos: APELLIDOS, estados: ESTADOS };
  await sequelize.query(
    `INSERT INTO pacientes (id, nombres, apellido_paterno, apellido_materno, fecha_nacimiento, sexo,
       municipio_codigo, created_at, updated_at)
     SELECT gen_random_uuid(), (ARRAY[:nombres])[1 + i % 20], (ARRAY[:apellidos])[1 + (i / 20) % 20],
            (ARRAY[:apellidos])[1 + (i / 400) % 20], DATE '2012-01-01' + (i % 4000),
            CASE WHEN i % 2 = 0 THEN 'femenino' ELSE 'masculino' END, '0801', now(), now()
       FROM generate_series(1, :n) i`,
    { replacements: r },
  );
  await sequelize.query(
    `INSERT INTO solicitudes (id, codigo, paciente_id, estado, etapa, coordinador_id, created_at,
       updated_at, ultimo_cambio_estado)
     SELECT gen_random_uuid(), 'HN-C' || row_number() OVER (), p.id,
            (ARRAY[:estados])[1 + (row_number() OVER ()) % 12], 'evaluacion',
            CASE WHEN (row_number() OVER ()) % 3 = 0 THEN CAST(:coordinador AS uuid) END,
            now() - ((row_number() OVER ()) % 700) * interval '1 day', now(),
            now() - ((row_number() OVER ()) % 700) * interval '1 day'
       FROM pacientes p`,
    { replacements: { ...r, coordinador: coordinador.id } },
  );
  await sequelize.query(
    `INSERT INTO historial_estados (id, solicitud_id, estado_anterior, estado_nuevo, etapa, created_at)
     SELECT gen_random_uuid(), s.id, NULL, e.estado, NULL, s.created_at + e.k * interval '3 days'
       FROM solicitudes s
       CROSS JOIN (VALUES (0, 'BORRADOR'), (1, 'CAPTURA'), (2, 'EN_REVISION'), (3, 'EN_EVALUACION'),
                          (4, 'DERIVADA_HN')) AS e(k, estado)`,
  );
  // 30 avisos por cada uno de 3 000 usuarios ficticios, más 300 para la familia de la bandeja.
  await sequelize.query(
    `INSERT INTO usuarios (id, correo, nombres, apellidos, idioma, estado, rol_id, created_at, updated_at)
     SELECT gen_random_uuid(), 'carga' || i || '@pruebas.test', 'Carga', 'Ficticia', 'es', 'activo',
            (SELECT id FROM roles WHERE codigo = 'familia'), now(), now()
       FROM generate_series(1, 3000) i`,
  );
  await sequelize.query(
    `INSERT INTO notificaciones (id, usuario_id, tipo, titulo, cuerpo, idioma, datos, leida_en, created_at, updated_at)
     SELECT gen_random_uuid(), u.id, 'CAMBIO_ESTADO', 'Aviso ficticio', 'Cuerpo ficticio', 'es', '{}',
            CASE WHEN g % 2 = 0 THEN now() END, now() - g * interval '1 hour', now()
       FROM usuarios u CROSS JOIN generate_series(1, 30) g
      WHERE u.correo LIKE 'carga%'`,
  );
  await sequelize.query(
    `INSERT INTO notificaciones (id, usuario_id, tipo, titulo, cuerpo, idioma, datos, leida_en, created_at, updated_at)
     SELECT gen_random_uuid(), :familia, 'CAMBIO_ESTADO', 'Aviso ficticio', 'Cuerpo ficticio', 'es', '{}',
            CASE WHEN g % 3 = 0 THEN now() END, now() - g * interval '1 hour', now()
       FROM generate_series(1, 300) g`,
    { replacements: { familia: familia.id } },
  );
  await sequelize.query('ANALYZE');
  return { familia, coordinador };
}

/** Corre `fn` y devuelve las consultas SELECT que hizo. */
async function consultasDe(fn) {
  const capturadas = [];
  const anterior = sequelize.options.logging;
  sequelize.options.logging = (sql) => capturadas.push(sql.replace(/^Executing \([^)]*\):\s*/, ''));
  const inicio = performance.now();
  try {
    await fn();
  } finally {
    sequelize.options.logging = anterior;
  }
  const ms = Math.round(performance.now() - inicio);
  return { ms, consultas: capturadas.filter((q) => /^\s*(WITH|SELECT)/i.test(q)) };
}

function resumenPlan(plan) {
  const nodos = [];
  const recorrer = (n) => {
    if (n['Index Name'] || n['Node Type'].includes('Seq Scan')) {
      nodos.push(
        `${n['Node Type']}${n['Index Name'] ? ` (${n['Index Name']})` : ''}${n['Relation Name'] ? ` on ${n['Relation Name']}` : ''}`,
      );
    }
    for (const hijo of n.Plans ?? []) recorrer(hijo);
  };
  recorrer(plan.Plan);
  return { ms: plan['Execution Time'], nodos: [...new Set(nodos)] };
}

async function explicar(nombre, fn) {
  const { ms, consultas } = await consultasDe(fn);
  console.log(`\n## ${nombre} — servicio completo: ${ms} ms, ${consultas.length} consultas`);
  for (const sql of consultas) {
    const [[fila]] = await sequelize.query(
      `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ${sql.replace(/;\s*$/, '')}`,
    );
    const { ms: duracion, nodos } = resumenPlan(fila['QUERY PLAN'][0]);
    console.log(`- ${duracion.toFixed(2)} ms · ${nodos.join(' · ') || 'sin tablas'}`);
    console.log(`  ${sql.replace(/\s+/g, ' ').slice(0, 160)}…`);
  }
}

(async () => {
  await limpiarBase();
  const t0 = Date.now();
  const { familia, coordinador } = await sembrar();
  const [[conteo]] = await sequelize.query(
    `SELECT (SELECT count(*) FROM solicitudes)::int AS solicitudes,
            (SELECT count(*) FROM pacientes)::int AS pacientes,
            (SELECT count(*) FROM historial_estados)::int AS historial,
            (SELECT count(*) FROM notificaciones)::int AS notificaciones`,
  );
  console.log(`Datos ficticios: ${JSON.stringify(conteo)} (${Date.now() - t0} ms)`);

  const coord = { id: coordinador.id, rol: 'coordinador' };
  await explicar('Tablero del coordinador (42), sin filtros', () =>
    tablero(coord, { page: 1, limit: 20 }),
  );
  await explicar('Tablero filtrado por estado EN_REVISION y "mis casos"', () =>
    tablero(coord, { estado: ['EN_REVISION'], mios: true, page: 1, limit: 20 }),
  );
  await explicar('Búsqueda por nombre ("lucia ficticio")', () =>
    tablero(coord, { q: 'lucia ficticio', page: 1, limit: 20 }),
  );
  await explicar('Búsqueda por código ("HN-C1234")', () =>
    tablero(coord, { q: 'HN-C1234', page: 1, limit: 20 }),
  );
  await explicar('Bandeja de notificaciones (32), no leídas', () =>
    notificaciones.listar(
      { id: familia.id, rol: 'familia' },
      { estado: 'no_leidas', page: 1, limit: 20 },
    ),
  );
  await explicar('Reportes (56), últimos 12 meses', () => reportes({}));

  await limpiarBase();
  await sequelize.close();
})().catch(async (err) => {
  console.error(err);
  try {
    await limpiarBase();
    await sequelize.close();
  } catch {
    // la base ya estaba cerrada
  }
  process.exit(1);
});
