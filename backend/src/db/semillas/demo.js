'use strict';

// Datos de demostración: SOLO desarrollo. Todo es ficticio y se ve ficticio.
// Usuarios *.demo@vanguardia.test con la contraseña de SEED_DEMO_CONTRASENA, 6 casos con su
// expediente (demo-expedientes.js) y 2 plantillas ficticias (demo-plantillas.js).
// Idempotente por partes: los usuarios y casos se crean si no existe la familia de demostración;
// las plantillas, si no existen; y cada expediente, si su caso sigue vacío.

const { randomUUID } = require('node:crypto');
const argon2 = require('argon2');
const { ESTADOS_SOLICITUD: E } = require('../../core/estados/constantes');
const { candidatas } = require('../../core/estados/transiciones');
const { sembrarPlantillasDemo, CODIGOS: CODIGOS_PLANTILLAS } = require('./demo-plantillas');
const { sembrarExpedientesDemo } = require('./demo-expedientes');
const { PREFIJO: PREFIJO_ARCHIVOS } = require('./demo-archivos');

const CORREO_CONTROL = 'familia.demo@vanguardia.test';
const DIA_MS = 24 * 60 * 60 * 1000;

const USUARIOS = [
  {
    clave: 'familia1',
    correo: CORREO_CONTROL,
    nombres: 'Familia Demo',
    apellidos: 'Uno',
    rol: 'familia',
  },
  {
    clave: 'familia2',
    correo: 'familia2.demo@vanguardia.test',
    nombres: 'Familia Demo',
    apellidos: 'Dos',
    rol: 'familia',
  },
  {
    clave: 'familia3',
    correo: 'familia3.demo@vanguardia.test',
    nombres: 'Familia Demo',
    apellidos: 'Tres',
    rol: 'familia',
  },
  {
    clave: 'voluntario',
    correo: 'voluntario.demo@vanguardia.test',
    nombres: 'Voluntario',
    apellidos: 'Demo',
    rol: 'voluntario',
  },
  {
    clave: 'coordinador',
    correo: 'coordinador.demo@vanguardia.test',
    nombres: 'Coordinador',
    apellidos: 'Demo',
    rol: 'coordinador',
  },
  {
    clave: 'admin',
    correo: 'admin.demo@vanguardia.test',
    nombres: 'Administrador',
    apellidos: 'Demo',
    rol: 'administrador',
  },
];

/** Un niño ficticio por solicitud (cada niño tiene una sola solicitud abierta). */
const CASOS = [
  {
    familia: 'familia1',
    nombres: 'Ana Demo',
    materno: 'Ficticia',
    nacimiento: '2017-03-14',
    sexo: 'femenino',
    municipio: '0801',
    estado: E.BORRADOR,
  },
  {
    familia: 'familia1',
    nombres: 'Luis Demo',
    materno: 'Ficticio',
    nacimiento: '2015-08-02',
    sexo: 'masculino',
    municipio: '0801',
    estado: E.CAPTURA,
    modalidad: 'fotos',
    voluntario: true,
  },
  {
    familia: 'familia2',
    nombres: 'Sofía Demo',
    materno: 'Ficticia',
    nacimiento: '2019-11-21',
    sexo: 'femenino',
    municipio: '0501',
    estado: E.EN_REVISION,
    voluntario: true,
  },
  {
    familia: 'familia2',
    nombres: 'Mateo Demo',
    materno: 'Ficticio',
    nacimiento: '2012-05-30',
    sexo: 'masculino',
    municipio: '0501',
    estado: E.EN_EVALUACION,
  },
  {
    familia: 'familia3',
    nombres: 'Valeria Demo',
    materno: 'Ficticia',
    nacimiento: '2016-01-09',
    sexo: 'femenino',
    municipio: '0601',
    estado: E.DERIVADA_HN,
    ruta: 'HONDURAS',
  },
  {
    familia: 'familia3',
    nombres: 'Diego Demo',
    materno: 'Ficticio',
    nacimiento: '2014-07-17',
    sexo: 'masculino',
    municipio: '1801',
    estado: E.ENVIADA,
    ruta: 'INTERNACIONAL',
  },
];

/** Recorrido de estados hasta el estado del caso (para historial_estados). */
const RECORRIDOS = {
  [E.BORRADOR]: [E.BORRADOR],
  [E.CAPTURA]: [E.BORRADOR, E.CAPTURA],
  [E.EN_REVISION]: [E.BORRADOR, E.CAPTURA, E.EN_REVISION],
  [E.EN_EVALUACION]: [E.BORRADOR, E.CAPTURA, E.EN_REVISION, E.EN_EVALUACION],
  [E.DERIVADA_HN]: [E.BORRADOR, E.CAPTURA, E.EN_REVISION, E.EN_EVALUACION, E.DERIVADA_HN],
  [E.ENVIADA]: [
    E.BORRADOR,
    E.CAPTURA,
    E.EN_REVISION,
    E.EN_EVALUACION,
    E.PAQUETE_EXTERIOR,
    E.EN_REVISION,
    E.COMPLETA,
    E.ENVIADA,
  ],
};

/**
 * Entrada de la bitácora que la app escribe con cada fila del historial: `solicitud.crear` al
 * crear la solicitud y `solicitud.<acción de la transición>` en cada cambio de estado.
 * @param {object} h Fila de `historial_estados` tal como se inserta.
 * @param {string} codigo Código del caso.
 */
function bitacoraDeCambio(h, codigo) {
  const crear = h.estado_anterior === null;
  const accion = crear
    ? 'crear'
    : (candidatas(h.estado_anterior, h.estado_nuevo)[0]?.accion ?? 'cambio_estado');
  return {
    id: randomUUID(),
    usuario_id: h.usuario_id,
    accion: `solicitud.${accion}`,
    entidad: 'solicitudes',
    entidad_id: h.solicitud_id,
    solicitud_id: h.solicitud_id,
    antes: crear ? null : JSON.stringify({ estado: h.estado_anterior }),
    despues: JSON.stringify(
      crear ? { codigo, estado: h.estado_nuevo } : { estado: h.estado_nuevo },
    ),
    ip: null,
    created_at: h.created_at,
  };
}

const PROVEEDORES = [
  {
    nombre: 'Clínica Demo Tegucigalpa',
    tipo: 'clinica',
    departamento: '08',
    municipio: '0801',
    especialidades: ['ortopedia_pediatrica'],
  },
  {
    nombre: 'Hospital Demo San Pedro Sula',
    tipo: 'hospital_publico',
    departamento: '05',
    municipio: '0501',
    especialidades: ['ortopedia_pediatrica', 'cirugia_plastica'],
  },
  {
    nombre: 'Jornada Médica Demo Choluteca',
    tipo: 'jornada_medica',
    departamento: '06',
    municipio: '0601',
    especialidades: ['medicina_fisica_rehabilitacion', 'ortopedia_pediatrica'],
  },
];

const NOTA_PROVEEDOR = 'Proveedor ficticio de demostración';

const fechaIso = (fecha) => fecha.toISOString().slice(0, 10);

const CORREOS = Object.freeze(USUARIOS.map((u) => u.correo));
const CORREOS_FAMILIA = Object.freeze(
  USUARIOS.filter((u) => u.rol === 'familia').map((u) => u.correo),
);

function exigirEntorno() {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Los datos de demostración no se cargan en producción');
  }
}

/**
 * Carga los datos de demostración.
 * @param {{ queryInterface: import('sequelize').QueryInterface, transaction: import('sequelize').Transaction, contrasena?: string, claves?: string[] }} p
 *   `claves` acumula las claves de los archivos subidos (para borrarlos si la transacción falla).
 * @returns {Promise<{ creado: boolean }>} `creado`: si se crearon los usuarios y los casos.
 */
async function sembrarDemo({ queryInterface, transaction, contrasena, claves }) {
  exigirEntorno();
  if (!contrasena || contrasena.length < 10) {
    throw new Error(
      'Define SEED_DEMO_CONTRASENA (al menos 10 caracteres) para los usuarios de demostración',
    );
  }
  const consultar = (sql, replacements) =>
    queryInterface.sequelize.query(sql, { replacements, transaction, type: 'SELECT' });

  const [existe] = await consultar('SELECT 1 AS uno FROM usuarios WHERE lower(correo) = :correo', {
    correo: CORREO_CONTROL,
  });
  if (!existe) await crearUsuariosYCasos({ queryInterface, transaction, contrasena });

  const filas = await consultar(
    'SELECT id, lower(correo) AS correo FROM usuarios WHERE lower(correo) IN (:correos)',
    {
      correos: CORREOS,
    },
  );
  const porCorreo = new Map(filas.map((f) => [f.correo, f.id]));
  const usuarios = Object.fromEntries(USUARIOS.map((u) => [u.clave, porCorreo.get(u.correo)]));

  await sembrarPlantillasDemo({ queryInterface, transaction, claves });
  await sembrarExpedientesDemo({
    queryInterface,
    transaction,
    usuarios,
    correosFamilia: CORREOS_FAMILIA,
    claves,
  });
  return { creado: !existe };
}

/** Usuarios, tutores, proveedores, niños y solicitudes con su historial (sin expediente). */
async function crearUsuariosYCasos({ queryInterface, transaction, contrasena }) {
  const s = queryInterface.sequelize;
  const consultar = (sql, replacements) =>
    s.query(sql, { replacements, transaction, type: 'SELECT' });
  const insertar = (tabla, filas) => queryInterface.bulkInsert(tabla, filas, { transaction });

  const roles = new Map(
    (await consultar('SELECT id, codigo FROM roles')).map((r) => [r.codigo, r.id]),
  );
  const hash = await argon2.hash(contrasena, { type: argon2.argon2id });
  const ahora = new Date();

  const usuarios = {};
  await insertar(
    'usuarios',
    USUARIOS.map((u) => {
      usuarios[u.clave] = randomUUID();
      return {
        id: usuarios[u.clave],
        correo: u.correo,
        hash_contrasena: hash,
        nombres: u.nombres,
        apellidos: u.apellidos,
        telefono: '+50400000000',
        idioma: 'es',
        estado: 'activo',
        rol_id: roles.get(u.rol),
        terminos_version: 'demo',
        terminos_aceptados_en: ahora,
        correo_verificado_en: ahora,
      };
    }),
  );

  const tutores = {};
  await insertar(
    'tutores',
    USUARIOS.filter((u) => u.rol === 'familia').map((u) => {
      tutores[u.clave] = randomUUID();
      return {
        id: tutores[u.clave],
        usuario_id: usuarios[u.clave],
        nombres: u.nombres,
        apellidos: u.apellidos,
        parentesco: 'madre',
        telefono: '+50400000000',
        correo: u.correo,
      };
    }),
  );

  const proveedores = PROVEEDORES.map((p) => ({
    id: randomUUID(),
    nombre: p.nombre,
    tipo: p.tipo,
    departamento_codigo: p.departamento,
    municipio_codigo: p.municipio,
    especialidades: s.literal(
      `ARRAY[${p.especialidades.map((e) => s.escape(e)).join(', ')}]::text[]`,
    ),
    contacto: JSON.stringify({ telefono: '+504 0000-0000', correo: 'proveedor@vanguardia.test' }),
    activo: true,
    notas: NOTA_PROVEEDOR,
  }));
  await insertar('proveedores_locales', proveedores);

  for (const caso of CASOS) {
    const pacienteId = randomUUID();
    await insertar('pacientes', [
      {
        id: pacienteId,
        nombres: caso.nombres,
        apellido_paterno: 'Prueba',
        apellido_materno: caso.materno,
        fecha_nacimiento: caso.nacimiento,
        sexo: caso.sexo,
        municipio_codigo: caso.municipio,
        direccion: 'Dirección ficticia de demostración',
        creado_por: usuarios[caso.familia],
      },
    ]);
    await insertar('paciente_tutor', [
      {
        paciente_id: pacienteId,
        tutor_id: tutores[caso.familia],
        es_responsable_legal: true,
        confirmado_en: ahora,
        confirmado_por: usuarios[caso.familia],
      },
    ]);

    const [{ n }] = await consultar("SELECT nextval('solicitud_codigo_seq') AS n");
    const recorrido = RECORRIDOS[caso.estado];
    const inicio = ahora.getTime() - recorrido.length * DIA_MS;
    const momento = (i) => new Date(inicio + i * DIA_MS);
    const etapaFinal = caso.ruta === 'INTERNACIONAL' ? 'paquete' : 'evaluacion';
    const solicitudId = randomUUID();
    const codigo = `HN-${String(n).padStart(4, '0')}`;
    const enviada = recorrido.indexOf(E.EN_REVISION);

    await insertar('solicitudes', [
      {
        id: solicitudId,
        codigo,
        paciente_id: pacienteId,
        modalidad: caso.estado === E.BORRADOR ? null : (caso.modalidad ?? 'app'),
        estado: caso.estado,
        etapa: etapaFinal,
        ruta_sugerida: caso.ruta ? 'POR_EVALUAR' : null,
        ruta_decidida: caso.ruta ?? null,
        paquete: caso.ruta === 'INTERNACIONAL' ? 'INTERNACIONAL' : null,
        faltantes_al_enviar: JSON.stringify([]),
        enviada_en: enviada >= 0 ? momento(enviada) : null,
        coordinador_id: enviada >= 0 ? usuarios.coordinador : null,
        creada_por: usuarios[caso.familia],
        ultimo_cambio_estado: momento(recorrido.length - 1),
      },
    ]);

    const historial = recorrido.map((estado, i) => ({
      id: randomUUID(),
      solicitud_id: solicitudId,
      estado_anterior: i === 0 ? null : recorrido[i - 1],
      estado_nuevo: estado,
      etapa:
        i > recorrido.indexOf(E.PAQUETE_EXTERIOR) && caso.ruta === 'INTERNACIONAL'
          ? 'paquete'
          : 'evaluacion',
      usuario_id: [E.BORRADOR, E.CAPTURA, E.EN_REVISION].includes(estado)
        ? usuarios[caso.familia]
        : usuarios.coordinador,
      nota: 'Historial de demostración',
      created_at: momento(i),
    }));
    await insertar('historial_estados', historial);
    await insertar(
      'bitacora',
      historial.map((h) => bitacoraDeCambio(h, codigo)),
    );

    if (caso.voluntario) {
      await insertar('asignaciones', [
        {
          id: randomUUID(),
          solicitud_id: solicitudId,
          voluntario_id: usuarios.voluntario,
          estado: caso.estado === E.CAPTURA ? 'pendiente_captura' : 'en_revision',
          activa: true,
          asignado_por: usuarios.coordinador,
        },
      ]);
    }

    if (caso.ruta) {
      await insertar('evaluaciones', [
        {
          id: randomUUID(),
          solicitud_id: solicitudId,
          ruta_sugerida: 'POR_EVALUAR',
          motivos: JSON.stringify([]),
          hechos: JSON.stringify({}),
          version_reglas: 1,
          ruta_decidida: caso.ruta,
          justificacion: 'Justificación ficticia de demostración, sin valor clínico.',
          evaluador_nombre: 'Médico Evaluador Demo',
          evaluador_cargo: 'Cargo de demostración',
          tipo_dictamen: 'medico_evaluador',
          fecha_dictamen: fechaIso(momento(recorrido.indexOf(E.EN_EVALUACION))),
          registrado_por: usuarios.coordinador,
          vigente: true,
        },
      ]);
    }

    if (caso.estado === E.DERIVADA_HN) {
      await insertar('derivaciones_locales', [
        {
          id: randomUUID(),
          solicitud_id: solicitudId,
          proveedor_id: proveedores[2].id,
          especialidad: 'ortopedia_pediatrica',
          fecha_cita: fechaIso(new Date(ahora.getTime() + 14 * DIA_MS)),
          hora_cita: '09:00',
          estado: 'programada',
          observaciones: 'Cita ficticia de demostración',
          registrado_por: usuarios.coordinador,
        },
      ]);
    }
  }
}

// foreign_key_violation (NO ACTION) y restrict_violation (ON DELETE RESTRICT, que Sequelize no
// traduce a SequelizeForeignKeyConstraintError).
const CHOQUES_LLAVE_FORANEA = new Set(['23503', '23001']);

/** Ejecuta una sentencia de la limpieza y traduce los choques de llaves foráneas. */
async function limpiar(queryInterface, transaction, sql, replacements) {
  try {
    await queryInterface.sequelize.query(sql, { replacements, transaction });
  } catch (err) {
    if (!CHOQUES_LLAVE_FORANEA.has(err.parent?.code)) throw err;
    const restriccion = err.parent.constraint ?? err.index ?? err.table;
    throw new Error(
      'No se pudieron quitar los datos de demostración: hay datos que no son de demostración ' +
        `que dependen de ellos (${restriccion}). Por ejemplo, un caso nuevo atendido ` +
        'con un usuario *.demo o que usó una plantilla o un proveedor de demostración. ' +
        'Para empezar de cero usa pnpm db:reset.',
      { cause: err },
    );
  }
}

const IDS = (tabla) => `(SELECT id FROM ${tabla})`;

/**
 * Quita todo lo que crea sembrarDemo y lo que se generó después sobre los casos y usuarios de
 * demostración (documentos, paquetes, mensajes, notificaciones, sesiones…). Si algo que no es de
 * demostración depende de ellos, no borra nada y lanza un error.
 * Los archivos se devuelven para borrarlos del almacenamiento después del commit.
 * @param {{ queryInterface: import('sequelize').QueryInterface, transaction: import('sequelize').Transaction }} p
 * @returns {Promise<{ claves: string[], carpetas: string[] }>}
 */
async function quitarDemo({ queryInterface, transaction }) {
  exigirEntorno();
  const sql = (texto, replacements) => limpiar(queryInterface, transaction, texto, replacements);
  const consultar = (texto, replacements) =>
    queryInterface.sequelize.query(texto, { replacements, transaction, type: 'SELECT' });
  const temporal = async (nombre, select, replacements) => {
    await sql(`DROP TABLE IF EXISTS ${nombre}`);
    await sql(`CREATE TEMP TABLE ${nombre} ON COMMIT DROP AS ${select}`, replacements);
  };

  await temporal('_demo_usuarios', 'SELECT id FROM usuarios WHERE lower(correo) IN (:correos)', {
    correos: CORREOS,
  });
  await temporal(
    '_demo_pacientes',
    `SELECT DISTINCT p.id FROM pacientes p
       LEFT JOIN paciente_tutor pt ON pt.paciente_id = p.id
       LEFT JOIN tutores t ON t.id = pt.tutor_id
      WHERE t.usuario_id IN ${IDS('_demo_usuarios')} OR p.creado_por IN ${IDS('_demo_usuarios')}`,
  );
  await temporal(
    '_demo_solicitudes',
    `SELECT id FROM solicitudes WHERE paciente_id IN ${IDS('_demo_pacientes')}`,
  );
  await temporal(
    '_demo_documentos',
    `SELECT id FROM documentos WHERE solicitud_id IN ${IDS('_demo_solicitudes')}`,
  );
  await temporal(
    '_demo_paquetes',
    `SELECT id FROM paquetes_pdf WHERE solicitud_id IN ${IDS('_demo_solicitudes')}`,
  );
  await temporal(
    '_demo_plantillas',
    'SELECT id FROM plantillas_formulario WHERE codigo IN (:codigos)',
    { codigos: Object.values(CODIGOS_PLANTILLAS) },
  );
  await temporal(
    '_demo_archivos',
    `SELECT id, clave FROM archivos
      WHERE clave LIKE :prefijo
         OR id IN (SELECT archivo_id FROM documento_paginas
                    WHERE documento_id IN ${IDS('_demo_documentos')})
         OR id IN (SELECT archivo_id FROM mensajes WHERE solicitud_id IN ${IDS('_demo_solicitudes')})
         OR id IN (SELECT archivo_id FROM paquetes_pdf WHERE id IN ${IDS('_demo_paquetes')})
         OR id IN (SELECT foto_archivo_id FROM pacientes WHERE id IN ${IDS('_demo_pacientes')})
         OR id IN (SELECT archivo_pdf_id FROM plantillas_formulario
                    WHERE id IN ${IDS('_demo_plantillas')})`,
    { prefijo: `${PREFIJO_ARCHIVOS}/%` },
  );
  const claves = (await consultar('SELECT clave FROM _demo_archivos')).map((f) => f.clave);
  const carpetas = (await consultar('SELECT id FROM _demo_paquetes')).map(
    (f) => `paquetes/paginas/${f.id}`,
  );

  const deCasos = `solicitud_id IN ${IDS('_demo_solicitudes')}`;
  const deUsuarios = `usuario_id IN ${IDS('_demo_usuarios')}`;
  await sql(
    `UPDATE tipos_documento SET plantilla_id = NULL WHERE plantilla_id IN ${IDS('_demo_plantillas')}`,
  );
  await sql(`DELETE FROM respuestas_shriners WHERE ${deCasos}`);
  await sql(`DELETE FROM envios WHERE ${deCasos}`);
  await sql(`DELETE FROM extracciones WHERE documento_id IN ${IDS('_demo_documentos')}`);
  await sql(`DELETE FROM solicitudes_correccion WHERE ${deCasos}`);
  await sql(`DELETE FROM consentimientos WHERE ${deCasos}`);
  await sql(`DELETE FROM profesionales_salud WHERE ${deCasos}`);
  await sql(`UPDATE documentos SET reemplaza_a = NULL WHERE ${deCasos}`);
  await sql(`DELETE FROM documentos WHERE ${deCasos}`);
  await sql(`DELETE FROM paquetes_pdf WHERE ${deCasos}`);
  await sql(`DELETE FROM mensajes WHERE ${deCasos}`);
  for (const tabla of ['notificaciones', 'registro_accesos', 'bitacora']) {
    await sql(`DELETE FROM ${tabla} WHERE ${deCasos} OR ${deUsuarios}`);
  }
  for (const tabla of ['historial_estados', 'asignaciones', 'evaluaciones']) {
    await sql(`DELETE FROM ${tabla} WHERE ${deCasos}`);
  }
  await sql(`UPDATE derivaciones_locales SET reemplaza_a = NULL WHERE ${deCasos}`);
  await sql(`DELETE FROM derivaciones_locales WHERE ${deCasos}`);
  await sql(`DELETE FROM solicitud_secciones WHERE ${deCasos}`);
  await sql(`DELETE FROM solicitudes WHERE id IN ${IDS('_demo_solicitudes')}`);
  await sql(`DELETE FROM pacientes WHERE id IN ${IDS('_demo_pacientes')}`);
  await sql(`DELETE FROM tutores WHERE ${deUsuarios}`);
  await sql('DELETE FROM proveedores_locales WHERE nombre IN (:nombres) AND notas = :notas', {
    nombres: PROVEEDORES.map((p) => p.nombre),
    notas: NOTA_PROVEEDOR,
  });
  await sql(`DELETE FROM plantillas_formulario WHERE id IN ${IDS('_demo_plantillas')}`);

  await sql(`UPDATE sesiones SET reemplazada_por = NULL WHERE ${deUsuarios}`);
  for (const tabla of [
    'sesiones',
    'preferencias',
    'dispositivos',
    'tokens_recuperacion',
    'claves_idempotencia',
  ]) {
    await sql(`DELETE FROM ${tabla} WHERE ${deUsuarios}`);
  }
  // Quién cambió una configuración o subió un archivo que no es de demostración: se olvida.
  await sql(
    `UPDATE configuracion SET actualizado_por = NULL WHERE actualizado_por IN ${IDS('_demo_usuarios')}`,
  );
  await sql(`DELETE FROM archivos WHERE id IN ${IDS('_demo_archivos')}`);
  await sql(`UPDATE archivos SET subido_por = NULL WHERE subido_por IN ${IDS('_demo_usuarios')}`);
  await sql(`DELETE FROM usuarios WHERE id IN ${IDS('_demo_usuarios')}`);
  return { claves, carpetas };
}

module.exports = { sembrarDemo, quitarDemo, CORREO_CONTROL, USUARIOS, CASOS, PROVEEDORES };
