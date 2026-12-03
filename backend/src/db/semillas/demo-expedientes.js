'use strict';

// Expedientes de los 6 casos de demostración (B8): SOLO desarrollo. Todo es ficticio y se ve
// ficticio: textos con "DEMO", teléfonos +504 0000…, correos @vanguardia.test y páginas generadas
// aquí con el aviso "DEMO — DOCUMENTO FICTICIO".
//
// Cada caso recibe lo que corresponde a su estado (core/estados y core/expediente):
// - Ana (BORRADOR): algunas secciones a medias.
// - Luis (CAPTURA, fotos, voluntario): un documento capturado y los demás pendientes de captura.
// - Sofía (EN_REVISION, voluntario): secciones completas, profesional con teléfono,
//   consentimientos decididos con hojas firmadas vinculadas y documentos capturados por validar.
// - Mateo (EN_EVALUACION): expediente de evaluación completo y validado, listo para decidir ruta.
// - Valeria (DERIVADA_HN): expediente de evaluación validado (su derivación la crea demo.js).
// - Diego (ENVIADA, INTERNACIONAL): expediente completo, paquete final generado y revisado, y el
//   envío registrado; el coordinador puede registrar la respuesta de Shriners.
//
// Las secciones se guardan ya normalizadas y con el estado que les da el validador de
// src/modules/solicitudes/esquemas (lo comprueba test/semillas-demo.test.js).
// Idempotente por caso: un caso que ya tiene secciones, documentos, profesional o consentimientos
// (o que ya no está en su estado de demostración) no se toca.

const { randomUUID } = require('node:crypto');
const { ESTADOS_SOLICITUD: E, ESTADOS_DOCUMENTO: D } = require('../../core/estados/constantes');
const { TIPO_DOCUMENTO_FIRMADO, TIPOS_CONSENTIMIENTO } = require('../../core/expediente');
const pdf = require('../../modules/paquetes/pdf');
const { interpretarOrigen, resolverElemento } = require('../../modules/paquetes/mapa');
const {
  IDIOMA_DE_PAQUETE,
  CONSENTIMIENTO_SECCIONES,
  CONSENTIMIENTO_ANEXOS,
} = require('../../modules/paquetes/generador');
const { guardarArchivoDemo, leerObjetoDemo, imagenDemo, pdfDemo } = require('./demo-archivos');

const HORA_MS = 60 * 60 * 1000;
const IP_DEMO = '192.0.2.10'; // Rango reservado para documentación (RFC 5737).
const DISPOSITIVO_DEMO = 'Dispositivo ficticio de demostración';

// --- Secciones (JSON Schema v1)

const EDUCACION_BASICA = (grado) => ({
  gradoEscolar: grado,
  asisteEscuela: 'si',
  educacionEspecial: 'no',
});

/**
 * Contenido de cada caso, por nombre del niño (CASOS de demo.js). `estado` de cada sección es el
 * que calcula el validador: `completa` o `incompleta`.
 */
const EXPEDIENTES = Object.freeze({
  'Ana Demo': {
    estado: E.BORRADOR,
    secciones: {
      informacion_medica: {
        estado: 'incompleta',
        datos: {
          diagnostico: 'DEMO: diagnóstico ficticio de escoliosis, sin valor clínico',
          atencionSolicitada: 'escoliosis',
        },
      },
      embarazo_nacimiento: {
        estado: 'incompleta',
        datos: { cuidadosPrenatales: 'si', tipoParto: 'vaginal' },
      },
      educacion: { estado: 'completa', datos: EDUCACION_BASICA('basica_3') },
    },
    documentos: [],
  },

  'Luis Demo': {
    estado: E.CAPTURA,
    asignacion: 'pendiente_captura',
    secciones: {},
    documentos: [{ tipo: 'fotos_condicion', estado: D.CAPTURADO, paginas: 2 }],
  },

  'Sofía Demo': {
    estado: E.EN_REVISION,
    asignacion: 'asignado',
    secciones: {
      informacion_medica: {
        estado: 'completa',
        datos: {
          diagnostico: 'DEMO: diagnóstico ficticio de pie zambo, sin valor clínico',
          fechaInicio: '2019-11',
          atencionSolicitada: 'pie_zambo',
          tratamientosPrevios: 'DEMO: yesos seriados ficticios',
          estudiosDisponibles: [{ descripcion: 'DEMO: radiografía ficticia', fecha: '2024-05' }],
        },
      },
      embarazo_nacimiento: {
        estado: 'completa',
        datos: {
          cuidadosPrenatales: 'si',
          pesoNacerKg: 3.1,
          momentoParto: 'en_fecha',
          tipoParto: 'vaginal',
          nacioDeNalgas: 'no',
          medicamentosEmbarazo: 'no',
          ucin: 'no',
        },
      },
      antecedentes_medicos: {
        estado: 'completa',
        datos: {
          condiciones: ['asma'],
          antecedentesFamiliares: 'no',
          cirugiasHospitalizaciones: 'no',
          transfusiones: 'no',
          problemasAnestesia: 'no_se',
        },
      },
      medicamentos_alergias: {
        estado: 'completa',
        datos: {
          usaMedicamentos: 'si',
          medicamentos: [
            {
              tipo: 'medicamento',
              nombre: 'DEMO: medicamento ficticio A',
              dosis: 'Dosis ficticia',
              motivo: 'Motivo ficticio',
            },
          ],
          alergias: 'no',
        },
      },
      crecimiento_movilidad: {
        estado: 'completa',
        datos: {
          sentarse: 'logrado',
          sentarseEdadMeses: 7,
          caminarConAyuda: 'logrado',
          caminarConAyudaEdadMeses: 14,
          caminarSolo: 'aun_no',
          ayudasTecnicas: ['zapatos_ortopedicos'],
          terapias: ['fisioterapia'],
        },
      },
      educacion: { estado: 'completa', datos: EDUCACION_BASICA('prebasica') },
    },
    profesional: {
      nombre: 'Dra. Demo Ficticia Uno',
      especialidad: 'ortopedia_pediatrica',
      telefono: '+50400000101',
      correo: 'medico1.demo@vanguardia.test',
    },
    consentimientos: {
      decisiones: {
        divulgacion_informacion_medica: 'acepta',
        marketing: 'no_acepta',
        telesalud: 'acepta',
        condiciones_atencion: 'acepta',
      },
      hojas: D.VALIDADO,
    },
    documentos: [
      { tipo: 'fotos_condicion', estado: D.CAPTURADO, paginas: 2 },
      { tipo: 'radiografias_informes', estado: D.CAPTURADO, paginas: 1, origen: 'jornada' },
      { tipo: 'certificacion_medica', estado: D.CAPTURADO, paginas: 1, formato: 'pdf' },
    ],
  },

  'Mateo Demo': {
    estado: E.EN_EVALUACION,
    secciones: {
      informacion_medica: {
        estado: 'completa',
        datos: {
          diagnostico: 'DEMO: diagnóstico ficticio de displasia de cadera, sin valor clínico',
          fechaInicio: '2015-03',
          atencionSolicitada: 'displasia_cadera',
          tratamientosPrevios: 'DEMO: arnés ficticio durante tres meses',
          cirugias: [
            {
              procedimiento: 'DEMO: procedimiento ficticio',
              fecha: '2016-01',
              lugar: 'Hospital Demo Ficticio',
            },
          ],
        },
      },
      embarazo_nacimiento: {
        estado: 'completa',
        datos: {
          cuidadosPrenatales: 'si',
          pesoNacerKg: 2.9,
          momentoParto: 'antes',
          tipoParto: 'cesarea',
          nacioDeNalgas: 'si',
          medicamentosEmbarazo: 'no',
          ucin: 'si',
          ucinDetalle: 'DEMO: estancia ficticia de cinco días',
        },
      },
      antecedentes_medicos: {
        estado: 'completa',
        datos: {
          antecedentesFamiliares: 'si',
          antecedentesFamiliaresDetalle: 'DEMO: antecedente familiar ficticio',
          cirugiasHospitalizaciones: 'si',
          cirugiasHospitalizacionesDetalle: 'DEMO: hospitalización ficticia',
          transfusiones: 'no',
          problemasAnestesia: 'no',
        },
      },
      medicamentos_alergias: {
        estado: 'completa',
        datos: {
          usaMedicamentos: 'no',
          alergias: 'si',
          alergiasTipo: 'DEMO: alergia ficticia',
          alergiasReaccion: 'DEMO: reacción ficticia leve',
        },
      },
      crecimiento_movilidad: {
        estado: 'completa',
        datos: {
          sentarse: 'logrado',
          sentarseEdadMeses: 6,
          caminarConAyuda: 'logrado',
          caminarConAyudaEdadMeses: 12,
          caminarSolo: 'logrado',
          caminarSoloEdadMeses: 20,
          ayudasTecnicas: ['muletas'],
          terapias: ['fisioterapia', 'otra'],
          terapiasOtra: 'DEMO: terapia ficticia',
          actividadesIndependientes: 'DEMO: se viste solo (dato ficticio)',
        },
      },
      educacion: {
        estado: 'completa',
        datos: { ...EDUCACION_BASICA('basica_8'), preocupaciones: 'DEMO: ninguna (dato ficticio)' },
      },
    },
    profesional: {
      nombre: 'Dr. Demo Ficticio Dos',
      especialidad: 'ortopedia_pediatrica',
      telefono: '+50400000102',
    },
    // Sin hojas firmadas: solo se piden si la ruta decidida es INTERNACIONAL (etapa de paquete).
    consentimientos: {
      decisiones: {
        divulgacion_informacion_medica: 'acepta',
        marketing: 'acepta',
        telesalud: 'no_acepta',
        condiciones_atencion: 'acepta',
      },
      hojas: null,
    },
    documentos: [
      { tipo: 'fotos_condicion', estado: D.VALIDADO, paginas: 2 },
      { tipo: 'radiografias_informes', estado: D.VALIDADO, paginas: 2 },
      { tipo: 'certificacion_medica', estado: D.VALIDADO, paginas: 1, formato: 'pdf' },
    ],
  },

  'Valeria Demo': {
    estado: E.DERIVADA_HN,
    secciones: {
      informacion_medica: {
        estado: 'completa',
        datos: {
          diagnostico:
            'DEMO: diagnóstico ficticio de diferencia de extremidades, sin valor clínico',
          fechaInicio: '2020-06',
          atencionSolicitada: 'diferencia_extremidades',
        },
      },
      antecedentes_medicos: {
        estado: 'completa',
        datos: {
          antecedentesFamiliares: 'no_se',
          cirugiasHospitalizaciones: 'no',
          transfusiones: 'no',
          problemasAnestesia: 'no',
        },
      },
      crecimiento_movilidad: {
        estado: 'completa',
        datos: {
          sentarse: 'logrado',
          sentarseEdadMeses: 6,
          caminarConAyuda: 'logrado',
          caminarConAyudaEdadMeses: 11,
          caminarSolo: 'logrado',
          caminarSoloEdadMeses: 15,
        },
      },
      educacion: { estado: 'completa', datos: EDUCACION_BASICA('basica_4') },
    },
    profesional: {
      nombre: 'Dra. Demo Ficticia Tres',
      especialidad: 'ortopedia_pediatrica',
      telefono: '+50400000103',
    },
    documentos: [
      { tipo: 'fotos_condicion', estado: D.VALIDADO, paginas: 1 },
      { tipo: 'radiografias_informes', estado: D.VALIDADO, paginas: 1 },
      { tipo: 'certificacion_medica', estado: D.VALIDADO, paginas: 1, formato: 'pdf' },
    ],
  },

  'Diego Demo': {
    estado: E.ENVIADA,
    secciones: {
      informacion_medica: {
        estado: 'completa',
        datos: {
          diagnostico: 'DEMO: diagnóstico ficticio de secuelas de quemadura, sin valor clínico',
          fechaInicio: '2018-09-15',
          atencionSolicitada: 'secuelas_quemaduras',
          tratamientosPrevios: 'DEMO: curaciones ficticias',
          estudiosDisponibles: [{ descripcion: 'DEMO: informe ficticio', fecha: '2025-02' }],
        },
      },
      embarazo_nacimiento: {
        estado: 'completa',
        datos: {
          cuidadosPrenatales: 'no_se',
          momentoParto: 'no_se',
          tipoParto: 'no_se',
          nacioDeNalgas: 'no_se',
          medicamentosEmbarazo: 'no_se',
          ucin: 'no_se',
        },
      },
      antecedentes_medicos: {
        estado: 'completa',
        datos: {
          condiciones: ['anemia', 'otra'],
          condicionesOtra: 'DEMO: condición ficticia',
          antecedentesFamiliares: 'no',
          cirugiasHospitalizaciones: 'si',
          cirugiasHospitalizacionesDetalle: 'DEMO: injerto ficticio',
          transfusiones: 'si',
          transfusionesDetalle: 'DEMO: transfusión ficticia',
          problemasAnestesia: 'no',
        },
      },
      medicamentos_alergias: {
        estado: 'completa',
        datos: {
          usaMedicamentos: 'si',
          medicamentos: [
            { tipo: 'suplemento', nombre: 'DEMO: suplemento ficticio', dosis: 'Dosis ficticia' },
          ],
          alergias: 'no_se',
        },
      },
      crecimiento_movilidad: {
        estado: 'completa',
        datos: {
          sentarse: 'logrado',
          sentarseEdadMeses: 7,
          caminarConAyuda: 'logrado',
          caminarConAyudaEdadMeses: 10,
          caminarSolo: 'logrado',
          caminarSoloEdadMeses: 13,
          terapias: ['terapia_ocupacional'],
        },
      },
      educacion: { estado: 'completa', datos: EDUCACION_BASICA('basica_6') },
    },
    profesional: {
      nombre: 'Dr. Demo Ficticio Cuatro',
      especialidad: 'cirugia_plastica',
      telefono: '+50400000104',
      correo: 'medico4.demo@vanguardia.test',
    },
    consentimientos: {
      decisiones: {
        divulgacion_informacion_medica: 'acepta',
        marketing: 'no_acepta',
        telesalud: 'acepta',
        condiciones_atencion: 'acepta',
      },
      hojas: D.VALIDADO,
    },
    // Modalidad app: solicitud_internacional y el cuestionario quedan cubiertos por las secciones.
    documentos: [
      { tipo: 'fotos_condicion', estado: D.VALIDADO, paginas: 2 },
      { tipo: 'radiografias_informes', estado: D.VALIDADO, paginas: 1 },
      { tipo: 'certificacion_medica', estado: D.VALIDADO, paginas: 1, formato: 'pdf' },
    ],
    paqueteFinal: true,
  },
});

// --- Consultas

function consultasDe(queryInterface, transaction) {
  const s = queryInterface.sequelize;
  return {
    consultar: (sql, replacements) => s.query(sql, { replacements, transaction, type: 'SELECT' }),
    ejecutar: (sql, replacements) => s.query(sql, { replacements, transaction }),
    insertar: (tabla, filas) => queryInterface.bulkInsert(tabla, filas, { transaction }),
  };
}

/**
 * Casos de demostración que existen en la base, con su familia, por nombre del niño.
 * @returns {Promise<Map<string, object>>}
 */
async function casosDemo(consultar, correosFamilia) {
  const filas = await consultar(
    `SELECT s.id, s.codigo, s.estado, s.etapa, s.modalidad, s.paquete, s.ruta_decidida,
            s.coordinador_id, s.paciente_id, p.nombres, u.id AS familia_id
       FROM solicitudes s
       JOIN pacientes p ON p.id = s.paciente_id
       JOIN paciente_tutor pt ON pt.paciente_id = p.id
       JOIN tutores t ON t.id = pt.tutor_id
       JOIN usuarios u ON u.id = t.usuario_id
      WHERE lower(u.correo) IN (:correos)
      ORDER BY s.created_at`,
    { correos: correosFamilia },
  );
  return new Map(filas.map((f) => [f.nombres, f]));
}

/** ¿El caso ya tiene contenido de expediente? */
async function tieneContenido(consultar, solicitudId) {
  const [fila] = await consultar(
    `SELECT EXISTS (SELECT 1 FROM solicitud_secciones WHERE solicitud_id = :id)
         OR EXISTS (SELECT 1 FROM documentos WHERE solicitud_id = :id)
         OR EXISTS (SELECT 1 FROM profesionales_salud WHERE solicitud_id = :id)
         OR EXISTS (SELECT 1 FROM consentimientos WHERE solicitud_id = :id) AS hay`,
    { id: solicitudId },
  );
  return fila.hay;
}

/** Momento en que el caso entró por primera (o última) vez a un estado, según su historial. */
async function lineaDeTiempo(consultar, solicitudId) {
  const historial = await consultar(
    `SELECT estado_nuevo, created_at FROM historial_estados
      WHERE solicitud_id = :id ORDER BY created_at`,
    { id: solicitudId },
  );
  const en = (estado, { ultimo = false } = {}) => {
    const lista = historial.filter((h) => h.estado_nuevo === estado);
    const h = ultimo ? lista.at(-1) : lista[0];
    return h ? new Date(h.created_at) : null;
  };
  const inicio = historial[0] ? new Date(historial[0].created_at) : new Date();
  return { en, inicio };
}

const despues = (fecha, horas) => new Date(fecha.getTime() + horas * HORA_MS);
const fechaHn = (fecha) => fecha.toLocaleDateString('en-CA', { timeZone: 'America/Tegucigalpa' });

// --- Siembra de un caso

async function sembrarCaso({ q, queryInterface, transaction, caso, def, usuarios, claves }) {
  const { consultar, ejecutar, insertar } = q;
  const t = await lineaDeTiempo(consultar, caso.id);
  const familia = caso.familia_id;
  const enCaptura = t.en(E.CAPTURA) ?? t.inicio;
  const enRevision = t.en(E.EN_REVISION) ?? enCaptura;
  const enPaquete = t.en(E.PAQUETE_EXTERIOR);
  const tipos = new Map(
    (await consultar('SELECT id, codigo, nombre_es FROM tipos_documento')).map((x) => [
      x.codigo,
      x,
    ]),
  );
  const [paciente] = await consultar(
    'SELECT nombres, apellido_paterno, apellido_materno FROM pacientes WHERE id = :id',
    { id: caso.paciente_id },
  );
  const nombreNino = [paciente.nombres, paciente.apellido_paterno, paciente.apellido_materno]
    .filter(Boolean)
    .join(' ');

  // Secciones
  const secciones = Object.entries(def.secciones);
  if (secciones.length) {
    await insertar(
      'solicitud_secciones',
      secciones.map(([seccion, { estado, datos }]) => ({
        id: randomUUID(),
        solicitud_id: caso.id,
        seccion,
        datos: JSON.stringify(datos),
        estado,
        version: 1,
        version_plantilla: 'v1',
        idioma: 'es',
        origen: 'app',
        actualizado_por: familia,
        created_at: despues(t.inicio, 2),
        updated_at: despues(t.inicio, 2),
      })),
    );
  }

  // Documentos con páginas ficticias guardadas en el almacenamiento
  const documentoDeTipo = new Map();
  const crearDocumento = async (d, { capturadoEn, validadoEn, titulo }) => {
    const tipo = tipos.get(d.tipo);
    if (!tipo) throw new Error(`Tipo de documento desconocido en la demostración: ${d.tipo}`);
    const id = randomUUID();
    const capturadoPor = d.origen === 'jornada' ? usuarios.voluntario : familia;
    for (let orden = 1; orden <= d.paginas; orden += 1) {
      const pdfPagina = d.formato === 'pdf';
      const buffer = pdfPagina
        ? await pdfDemo({
            titulo: titulo ?? tipo.nombre_es,
            lineas: [
              `Paciente (ficticio): ${nombreNino}`,
              ...(d.lineas ?? ['Contenido ficticio de demostración, sin valor clínico ni legal.']),
            ],
          })
        : await imagenDemo({
            titulo: tipo.nombre_es,
            pagina: orden,
            total: d.paginas,
            tono: orden * 6,
          });
      const archivoId = await guardarArchivoDemo({
        queryInterface,
        transaction,
        buffer,
        mime: pdfPagina ? 'application/pdf' : 'image/png',
        carpeta: 'documentos',
        subidoPor: capturadoPor,
        claves,
      });
      if (orden === 1) {
        await insertar('documentos', [
          {
            id,
            solicitud_id: caso.id,
            tipo_documento_id: tipo.id,
            version: 1,
            vigente: true,
            estado: d.estado,
            paginas_declaradas: d.paginas,
            origen: d.origen ?? 'app',
            capturado_por: capturadoPor,
            capturado_en: capturadoEn,
            validado_por: d.estado === D.VALIDADO ? usuarios.coordinador : null,
            validado_en: d.estado === D.VALIDADO ? validadoEn : null,
            created_at: capturadoEn,
            updated_at: validadoEn ?? capturadoEn,
          },
        ]);
      }
      await insertar('documento_paginas', [
        { id: randomUUID(), documento_id: id, orden, archivo_id: archivoId },
      ]);
    }
    documentoDeTipo.set(d.tipo, id);
    return id;
  };

  const validadoEvaluacion = despues(enRevision, 6);
  for (const d of def.documentos) {
    await crearDocumento(d, {
      capturadoEn: despues(enCaptura, 4),
      validadoEn: validadoEvaluacion,
      titulo:
        d.tipo === 'certificacion_medica' ? 'Certificación médica ficticia (DEMO)' : undefined,
    });
  }

  // Profesional de salud con su certificación
  if (def.profesional) {
    await insertar('profesionales_salud', [
      {
        id: randomUUID(),
        solicitud_id: caso.id,
        nombre: def.profesional.nombre,
        especialidad: def.profesional.especialidad,
        telefono: def.profesional.telefono,
        correo: def.profesional.correo ?? null,
        documento_certificacion_id: documentoDeTipo.get('certificacion_medica') ?? null,
        created_at: despues(t.inicio, 3),
        updated_at: despues(t.inicio, 3),
      },
    ]);
  }

  // Consentimientos: texto abierto, decisión y, si corresponde, la hoja firmada vinculada
  if (def.consentimientos) {
    const textos = new Map(
      (
        await consultar(
          `SELECT DISTINCT ON (tipo) id, tipo, titulo FROM textos_consentimiento
            WHERE idioma = 'es' AND vigente_desde <= now() ORDER BY tipo, version DESC`,
        )
      ).map((x) => [x.tipo, x]),
    );
    const [config] = await consultar(
      "SELECT valor FROM configuracion WHERE clave = 'consentimientos.requieren_firma'",
    );
    const conFirma = new Set(Array.isArray(config?.valor) ? config.valor : TIPOS_CONSENTIMIENTO);
    const decididoEn = despues(t.inicio, 4);
    // Las hojas firmadas se piden en la etapa de paquete; en los demás casos llegaron antes.
    const capturaHojas = enPaquete ? despues(enPaquete, 4) : despues(enCaptura, 5);
    const validacionHojas = enPaquete
      ? despues(t.en(E.EN_REVISION, { ultimo: true }), 6)
      : validadoEvaluacion;
    for (const [tipo, decision] of Object.entries(def.consentimientos.decisiones)) {
      const texto = textos.get(tipo);
      if (!texto) throw new Error(`Falta el texto de consentimiento ${tipo}`);
      const firma = decision === 'acepta' && conFirma.has(tipo);
      let documentoFirmadoId = null;
      if (firma && def.consentimientos.hojas) {
        documentoFirmadoId = await crearDocumento(
          {
            tipo: TIPO_DOCUMENTO_FIRMADO[tipo],
            estado: def.consentimientos.hojas,
            paginas: 1,
            formato: 'pdf',
            lineas: [
              `Consentimiento: ${texto.titulo}`,
              'Decisión: acepta (dato ficticio)',
              'Firma: [firma ficticia de demostración — no es una firma real]',
            ],
          },
          {
            capturadoEn: capturaHojas,
            validadoEn: validacionHojas,
            titulo: 'Hoja de consentimiento firmada (DEMO)',
          },
        );
      }
      const firmada = documentoFirmadoId && def.consentimientos.hojas === D.VALIDADO;
      await insertar('consentimientos', [
        {
          id: randomUUID(),
          solicitud_id: caso.id,
          tipo,
          texto_id: texto.id,
          decision,
          texto_abierto_en: despues(decididoEn, -0.25),
          decidido_por: familia,
          decidido_en: decididoEn,
          ip: IP_DEMO,
          dispositivo: DISPOSITIVO_DEMO,
          estado_firma: firma ? (firmada ? 'firmado' : 'pendiente') : 'no_aplica',
          documento_firmado_id: documentoFirmadoId,
          created_at: despues(decididoEn, -0.25),
          updated_at: decididoEn,
        },
      ]);
    }
  }

  if (def.asignacion) {
    await ejecutar(
      `UPDATE asignaciones SET estado = :estado, updated_at = now()
        WHERE solicitud_id = :id AND activa`,
      { estado: def.asignacion, id: caso.id },
    );
  }

  if (def.paqueteFinal) {
    await sembrarPaqueteYEnvio({ q, queryInterface, transaction, caso, t, usuarios, claves });
  }
}

// --- Paquete final y envío (Diego)

/** Datos del caso para el mapa de campos, como contextoDelCaso del generador. */
async function contextoDelCaso(consultar, caso) {
  const [p] = await consultar(
    `SELECT p.*, m.nombre AS municipio_nombre, d.nombre AS departamento_nombre
       FROM pacientes p
       LEFT JOIN municipios m ON m.codigo = p.municipio_codigo
       LEFT JOIN departamentos d ON d.codigo = m.departamento_codigo
      WHERE p.id = :id`,
    { id: caso.paciente_id },
  );
  const [tutor] = await consultar(
    `SELECT t.* FROM paciente_tutor pt JOIN tutores t ON t.id = pt.tutor_id
      WHERE pt.paciente_id = :id AND pt.es_responsable_legal ORDER BY pt.created_at LIMIT 1`,
    { id: caso.paciente_id },
  );
  const [prof] = await consultar('SELECT * FROM profesionales_salud WHERE solicitud_id = :id', {
    id: caso.id,
  });
  const secciones = await consultar(
    'SELECT seccion, datos FROM solicitud_secciones WHERE solicitud_id = :id',
    { id: caso.id },
  );
  const consentimientos = await consultar(
    'SELECT tipo, decision FROM consentimientos WHERE solicitud_id = :id',
    { id: caso.id },
  );
  const items = await consultar(
    'SELECT tipo, codigo, etiqueta_es, etiqueta_en FROM catalogos_items',
  );
  const etiquetas = new Map(items.map((i) => [`${i.tipo}:${i.codigo}`, i]));
  const unir = (...partes) => partes.filter(Boolean).join(' ') || null;
  return {
    solicitud: { codigo: caso.codigo },
    paciente: {
      nombres: p.nombres,
      apellidoPaterno: p.apellido_paterno,
      apellidoMaterno: p.apellido_materno,
      apellidos: unir(p.apellido_paterno, p.apellido_materno),
      nombreCompleto: unir(p.nombres, p.apellido_paterno, p.apellido_materno),
      fechaNacimiento: p.fecha_nacimiento,
      sexo: p.sexo,
      direccion: p.direccion,
      municipio: p.municipio_nombre,
      departamento: p.departamento_nombre,
    },
    tutorResponsable: tutor
      ? {
          nombres: tutor.nombres,
          apellidos: tutor.apellidos,
          nombreCompleto: unir(tutor.nombres, tutor.apellidos),
          parentesco: tutor.parentesco,
          telefono: tutor.telefono,
          correo: tutor.correo,
          direccion: tutor.direccion,
        }
      : null,
    profesional: prof
      ? {
          nombre: prof.nombre,
          especialidad: prof.especialidad,
          telefono: prof.telefono,
          correo: prof.correo,
        }
      : null,
    secciones: new Map(secciones.map((x) => [x.seccion, x.datos ?? {}])),
    consentimientos: new Map(consentimientos.map((c) => [c.tipo, { decision: c.decision }])),
    etiqueta(tipo, codigo, idioma) {
      const item = etiquetas.get(`${tipo}:${codigo}`);
      if (!item) return codigo;
      return idioma === 'en' ? item.etiqueta_en : item.etiqueta_es;
    },
  };
}

async function configuracionDe(consultar, clave, porDefecto) {
  const [fila] = await consultar('SELECT valor FROM configuracion WHERE clave = :clave', { clave });
  return fila?.valor && typeof fila.valor === 'object' ? fila.valor : porDefecto;
}

/**
 * Arma el PDF del paquete final con las mismas piezas que el generador del módulo paquetes
 * (pdf.js y mapa.js): plantillas activas rellenas y aplanadas, y los documentos VALIDADO como
 * anexos. Respeta los consentimientos igual que el generador.
 */
async function armarPaquete(consultar, caso) {
  const idioma = IDIOMA_DE_PAQUETE[caso.paquete] ?? 'es';
  const ctx = await contextoDelCaso(consultar, caso);
  const implicitos = await configuracionDe(
    consultar,
    'paquete.consentimiento_secciones',
    CONSENTIMIENTO_SECCIONES,
  );
  const porCategoria = await configuracionDe(
    consultar,
    'paquete.consentimiento_anexos',
    CONSENTIMIENTO_ANEXOS,
  );
  const acepta = (tipo) => ctx.consentimientos.get(tipo)?.decision === 'acepta';
  const plantillas = await consultar(
    `SELECT p.id, p.codigo, p.nombre, p.version, p.metodo, p.mapa_campos, a.clave
       FROM plantillas_formulario p JOIN archivos a ON a.id = p.archivo_pdf_id
      WHERE p.paquete = :paquete AND p.activa ORDER BY p.orden, p.codigo`,
    { paquete: caso.paquete },
  );
  if (!plantillas.length) throw new Error(`Sin plantillas activas para ${caso.paquete}`);

  const salida = await pdf.crearPaquete({ titulo: `Paquete ${caso.codigo}` });
  const usadas = [];
  const avisos = [];
  for (const plantilla of plantillas) {
    const doc = await pdf.abrir(await leerObjetoDemo(plantilla.clave));
    const valores = plantilla.mapa_campos.map((el) => {
      const origen = interpretarOrigen(el.origen);
      const destino = el.destino ?? el.destinoCoordenadas;
      const campo = el.destino?.campoPdf ?? `p${el.destinoCoordenadas.pagina}:${el.origen}`;
      const exigidos = [
        el.requiereConsentimiento,
        origen.tipo === 'seccion' && implicitos[origen.seccion],
      ];
      const falta = exigidos.filter(Boolean).find((tipo) => !acepta(tipo));
      if (falta) {
        avisos.push({
          tipo: 'campo_omitido_por_consentimiento',
          plantilla: plantilla.codigo,
          campo,
          consentimiento: falta,
        });
        return el.tipo === 'casilla' ? { ...destino, marcada: false } : { ...destino };
      }
      return { ...destino, ...(resolverElemento(el, origen, ctx, idioma) ?? {}), etiqueta: campo };
    });
    const { recortados } =
      plantilla.metodo === 'campo'
        ? await pdf.rellenarPorCampo(doc, valores)
        : await pdf.dibujarPorCoordenadas(doc, valores);
    const { firmas } = pdf.aplanar(doc);
    for (const c of recortados)
      avisos.push({ tipo: 'campo_recortado', plantilla: plantilla.codigo, campo: c });
    for (const c of firmas)
      avisos.push({ tipo: 'firma_pendiente', plantilla: plantilla.codigo, campo: c });
    usadas.push({
      tipo: 'plantilla',
      id: plantilla.id,
      codigo: plantilla.codigo,
      nombre: plantilla.nombre,
      version: plantilla.version,
      paginas: await pdf.agregarDocumento(salida, doc),
    });
  }

  // Anexos: el documento VALIDADO de cada requisito activo, en el orden de los requisitos.
  const requeridos = await consultar(
    `SELECT d.id, d.version, td.codigo, td.categoria
       FROM requisitos_ruta r
       JOIN tipos_documento td ON td.id = r.tipo_documento_id AND td.activo
       JOIN documentos d ON d.tipo_documento_id = td.id AND d.solicitud_id = :id AND d.vigente
      WHERE r.activo AND r.ruta IN ('EVALUACION', :paquete) AND d.estado = :validado
      ORDER BY r.orden, r.ruta`,
    { id: caso.id, paquete: caso.paquete, validado: D.VALIDADO },
  );
  const anexos = requeridos.filter((a, i) => requeridos.findIndex((b) => b.id === a.id) === i);
  for (const anexo of anexos) {
    const consentimiento = porCategoria[anexo.categoria];
    if (consentimiento && !acepta(consentimiento)) {
      avisos.push({
        tipo: 'anexo_omitido_por_consentimiento',
        documento: anexo.codigo,
        consentimiento,
      });
      continue;
    }
    const paginas = await consultar(
      `SELECT a.clave, a.mime FROM documento_paginas dp JOIN archivos a ON a.id = dp.archivo_id
        WHERE dp.documento_id = :id ORDER BY dp.orden`,
      { id: anexo.id },
    );
    let total = 0;
    for (const p of paginas) {
      total += await pdf.agregarAnexo(salida, {
        mime: p.mime,
        bytes: await leerObjetoDemo(p.clave),
      });
    }
    usadas.push({
      tipo: 'anexo',
      documentoId: anexo.id,
      codigo: anexo.codigo,
      version: anexo.version,
      paginas: total,
    });
  }
  return {
    bytes: Buffer.from(await salida.save()),
    numeroPaginas: salida.getPageCount(),
    usadas,
    avisos,
  };
}

async function sembrarPaqueteYEnvio({ q, queryInterface, transaction, caso, t, usuarios, claves }) {
  const completa = t.en(E.COMPLETA);
  const enviada = t.en(E.ENVIADA);
  if (!completa || !enviada || !caso.paquete) return;
  const paquete = await armarPaquete(q.consultar, caso);
  const archivoId = await guardarArchivoDemo({
    queryInterface,
    transaction,
    buffer: paquete.bytes,
    mime: 'application/pdf',
    carpeta: 'paquetes',
    subidoPor: null,
    claves,
  });
  const paqueteId = randomUUID();
  const generado = despues(completa, 2);
  const revisado = despues(completa, 3);
  await q.insertar('paquetes_pdf', [
    {
      id: paqueteId,
      solicitud_id: caso.id,
      paquete: caso.paquete,
      tipo: 'final',
      estado: 'listo',
      progreso: 100,
      archivo_id: archivoId,
      numero_paginas: paquete.numeroPaginas,
      plantillas_usadas: JSON.stringify(paquete.usadas),
      avisos: JSON.stringify(paquete.avisos),
      generado_por: usuarios.coordinador,
      revisado_por: usuarios.coordinador,
      revisado_en: revisado,
      created_at: generado,
      updated_at: revisado,
    },
  ]);
  await q.insertar('envios', [
    {
      id: randomUUID(),
      solicitud_id: caso.id,
      paquete_pdf_id: paqueteId,
      destino: caso.paquete,
      fecha: fechaHn(enviada),
      metodo: 'correo',
      guia: null,
      observaciones:
        'Envío ficticio de demostración. Es un registro interno: no es una aceptación de Shriners.',
      registrado_por: usuarios.coordinador,
      created_at: enviada,
      updated_at: enviada,
    },
  ]);
}

/**
 * Llena los expedientes de los casos de demostración que estén vacíos.
 * @param {{ queryInterface: import('sequelize').QueryInterface,
 *   transaction: import('sequelize').Transaction, usuarios: Record<string, string>,
 *   correosFamilia: string[], claves?: string[] }} p `usuarios`: id por clave (voluntario,
 *   coordinador…).
 * @returns {Promise<{ sembrados: string[], omitidos: string[] }>}
 */
async function sembrarExpedientesDemo({
  queryInterface,
  transaction,
  usuarios,
  correosFamilia,
  claves,
}) {
  const q = consultasDe(queryInterface, transaction);
  const casos = await casosDemo(q.consultar, correosFamilia);
  const sembrados = [];
  const omitidos = [];
  for (const [nombre, def] of Object.entries(EXPEDIENTES)) {
    const caso = casos.get(nombre);
    if (!caso || caso.estado !== def.estado || (await tieneContenido(q.consultar, caso.id))) {
      omitidos.push(nombre);
      continue;
    }
    await sembrarCaso({ q, queryInterface, transaction, caso, def, usuarios, claves });
    sembrados.push(nombre);
  }
  return { sembrados, omitidos };
}

module.exports = { EXPEDIENTES, sembrarExpedientesDemo, armarPaquete };
