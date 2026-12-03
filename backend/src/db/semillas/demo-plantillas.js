'use strict';

// Plantillas de demostración (B6): SOLO desarrollo. Dos PDF generados aquí con pdf-lib, con
// "DEMO — PLANTILLA FICTICIA, NO OFICIAL" en cada página. No son los formularios de Shriners:
// sirven para que el paquete PDF se pueda generar y para que el OCR se dispare al capturar
// `solicitud_internacional`.
//
// - INTERNACIONAL: formulario rellenable de 2 páginas (método `campo`) con zonas de OCR. El tipo
//   de documento `solicitud_internacional` queda vinculado a ella.
// - MEXICO: "escaneado" de 2 páginas sin campos (método `coordenadas`).
//
// No se crean si el paquete ya tiene plantillas activas que no son de demostración (las oficiales
// cargadas por el administrador): un paquete real nunca debe llevar una plantilla ficticia.

const { PDFDocument, StandardFonts, rgb } = require('pdf-lib');
const { CATALOGOS } = require('./index');
const { guardarArchivoDemo, marcarPaginaDemo } = require('./demo-archivos');

const AVISO_PLANTILLA = 'DEMO — PLANTILLA FICTICIA, NO OFICIAL';
const CARTA = Object.freeze([612, 792]);
const TIPO_DOCUMENTO_OCR = 'solicitud_internacional';

const CODIGOS = Object.freeze({
  INTERNACIONAL: 'demo_solicitud_internacional',
  MEXICO: 'demo_formulario_mexico',
});

// --- INTERNACIONAL: formulario rellenable

const X_CAMPO = 250;
const ANCHO_CAMPO = 310;
const fila = (i) => 640 - i * 36;

/**
 * Campos del formulario internacional, por página. `origen` y `tipo` arman el mapa de campos;
 * `zona` (opcional) la zona de OCR que lee ese mismo recuadro.
 */
const CAMPOS_INTERNACIONAL = Object.freeze([
  // Página 1: paciente y responsable
  {
    p: 1,
    i: 0,
    nombre: 'PatientLastName',
    etiqueta: 'Patient last names',
    origen: 'paciente.apellidos',
  },
  {
    p: 1,
    i: 1,
    nombre: 'PatientFirstName',
    etiqueta: 'Patient first names',
    origen: 'paciente.nombres',
  },
  {
    p: 1,
    i: 2,
    nombre: 'DateOfBirth',
    etiqueta: 'Date of birth (MM/DD/YYYY)',
    origen: 'paciente.fechaNacimiento',
    tipo: 'fecha',
    formato: 'MM/DD/AAAA',
  },
  {
    p: 1,
    i: 3,
    nombre: 'SexFemale',
    etiqueta: 'Sex',
    opcion: 'Female',
    origen: 'paciente.sexo',
    tipo: 'casilla',
    valor: 'femenino',
  },
  {
    p: 1,
    i: 3,
    x: 340,
    nombre: 'SexMale',
    opcion: 'Male',
    origen: 'paciente.sexo',
    tipo: 'casilla',
    valor: 'masculino',
  },
  {
    p: 1,
    i: 4,
    nombre: 'CaseCode',
    etiqueta: 'Case code (Vanguardia)',
    origen: 'solicitud.codigo',
  },
  { p: 1, i: 5, nombre: 'Municipality', etiqueta: 'Municipality', origen: 'paciente.municipio' },
  { p: 1, i: 6, nombre: 'Department', etiqueta: 'Department', origen: 'paciente.departamento' },
  { p: 1, i: 7, nombre: 'Address', etiqueta: 'Address', origen: 'paciente.direccion' },
  {
    p: 1,
    i: 8,
    nombre: 'GuardianName',
    etiqueta: 'Parent / guardian',
    origen: 'tutorResponsable.nombreCompleto',
  },
  {
    p: 1,
    i: 9,
    nombre: 'GuardianRelationship',
    etiqueta: 'Relationship',
    origen: 'tutorResponsable.parentesco',
  },
  {
    p: 1,
    i: 10,
    nombre: 'GuardianPhone',
    etiqueta: 'Guardian phone',
    origen: 'tutorResponsable.telefono',
  },
  {
    p: 1,
    i: 11,
    nombre: 'GuardianEmail',
    etiqueta: 'Guardian email',
    origen: 'tutorResponsable.correo',
  },
  // Página 2: información médica (lo que cuenta la familia; nunca un diagnóstico del sistema)
  {
    p: 2,
    i: 0,
    alto: 48,
    multilinea: true,
    nombre: 'Diagnosis',
    etiqueta: 'Diagnosis (as reported)',
    origen: 'seccion.informacion_medica./diagnostico',
    zona: { campo: 'diagnostico', tipo: 'texto' },
  },
  {
    p: 2,
    i: 2,
    nombre: 'OnsetDate',
    etiqueta: 'Onset date (MM/DD/YYYY)',
    origen: 'seccion.informacion_medica./fechaInicio',
    tipo: 'fecha',
    formato: 'MM/DD/AAAA',
    zona: { campo: 'fecha_inicio', tipo: 'fecha', formato: 'MM/DD/AAAA' },
  },
  {
    p: 2,
    i: 3,
    nombre: 'CareRequested',
    etiqueta: 'Care requested',
    origen: 'seccion.informacion_medica./atencionSolicitada',
    zona: {
      campo: 'atencion_solicitada',
      tipo: 'opcion',
      opciones: CATALOGOS.tipo_atencion.map((c) => c.codigo),
    },
  },
  {
    p: 2,
    i: 4,
    nombre: 'PreviousTreatments',
    etiqueta: 'Previous treatments',
    origen: 'seccion.informacion_medica./tratamientosPrevios',
  },
  {
    p: 2,
    i: 5,
    nombre: 'BirthWeightKg',
    etiqueta: 'Birth weight (kg)',
    origen: 'seccion.embarazo_nacimiento./pesoNacerKg',
    zona: { campo: 'peso_nacer', tipo: 'numero' },
  },
  ...[
    ['BirthVaginal', 'Vaginal', 'vaginal', X_CAMPO, 'Birth type'],
    ['BirthCesarean', 'C-section', 'cesarea', 340],
    ['BirthUnknown', 'Unknown', 'no_se', 440],
  ].map(([nombre, opcion, valor, x, etiqueta]) => ({
    p: 2,
    i: 6,
    x,
    nombre,
    etiqueta,
    opcion,
    origen: 'seccion.embarazo_nacimiento./tipoParto',
    tipo: 'casilla',
    valor,
    zona: { campo: `tipo_parto_${valor}`, tipo: 'casilla', grupo: 'tipo_parto', valor },
  })),
  {
    p: 2,
    i: 7,
    nombre: 'Allergies',
    etiqueta: 'Allergies (yes / no / unknown)',
    origen: 'seccion.medicamentos_alergias./alergias',
    zona: { campo: 'alergias', tipo: 'opcion', opciones: ['no', 'si', 'no_se'] },
  },
  {
    p: 2,
    i: 8,
    nombre: 'PhysicianName',
    etiqueta: 'Treating physician',
    origen: 'profesional.nombre',
  },
  {
    p: 2,
    i: 9,
    nombre: 'PhysicianSpecialty',
    etiqueta: 'Specialty',
    origen: 'profesional.especialidad',
  },
  {
    p: 2,
    i: 10,
    nombre: 'PhysicianPhone',
    etiqueta: 'Physician phone',
    origen: 'profesional.telefono',
  },
  {
    p: 2,
    i: 11,
    nombre: 'TelehealthConsent',
    etiqueta: 'Telehealth consent',
    opcion: 'Accepted',
    origen: 'consentimiento.telesalud.decision',
    tipo: 'casilla',
  },
]);

/** Rectángulo (puntos PDF, origen abajo a la izquierda) del recuadro de un campo. */
function rectangulo(c) {
  if (c.tipo === 'casilla') return { x: c.x ?? X_CAMPO, y: fila(c.i), ancho: 14, alto: 14 };
  const alto = c.alto ?? 18;
  return { x: c.x ?? X_CAMPO, y: fila(c.i) + 18 - alto, ancho: ANCHO_CAMPO, alto };
}

const redondear = (n) => Math.round(n * 10000) / 10000;

/** Caja normalizada (0 a 1, origen arriba a la izquierda, como la imagen) de un recuadro. */
function cajaDe(r) {
  const [ancho, alto] = CARTA;
  return {
    x: redondear(r.x / ancho),
    y: redondear(1 - (r.y + r.alto) / alto),
    ancho: redondear(r.ancho / ancho),
    alto: redondear(r.alto / alto),
  };
}

const MAPA_INTERNACIONAL = Object.freeze(
  CAMPOS_INTERNACIONAL.map((c) => ({
    destino: { campoPdf: c.nombre },
    origen: c.origen,
    tipo: c.tipo ?? 'texto',
    ...(c.formato ? { formato: c.formato } : {}),
    ...(c.valor !== undefined ? { valor: c.valor } : {}),
  })),
);

const SECCION_DE_ORIGEN = /^seccion\.([a-z_]+)\.(\/.+)$/;

const ZONAS_INTERNACIONAL = Object.freeze(
  CAMPOS_INTERNACIONAL.filter((c) => c.zona).map((c) => {
    const [, seccion, rutaDato] = SECCION_DE_ORIGEN.exec(c.origen);
    return { ...c.zona, seccion, rutaDato, pagina: c.p, caja: cajaDe(rectangulo(c)) };
  }),
);

async function fuentes(doc) {
  return {
    normal: await doc.embedFont(StandardFonts.Helvetica),
    negrita: await doc.embedFont(StandardFonts.HelveticaBold),
  };
}

function encabezado(pagina, f, titulo, subtitulo) {
  marcarPaginaDemo(pagina, f.normal, f.negrita, AVISO_PLANTILLA);
  pagina.drawText(titulo, { x: 50, y: 700, size: 15, font: f.negrita });
  pagina.drawText(subtitulo, { x: 50, y: 682, size: 9, font: f.normal, color: rgb(0.3, 0.3, 0.3) });
}

/** PDF del formulario internacional ficticio (2 páginas, rellenable). */
async function pdfInternacional() {
  const doc = await PDFDocument.create();
  doc.setTitle(`${AVISO_PLANTILLA} — International application (fictitious)`);
  doc.setProducer('Vanguardia (semilla de demostración)');
  const f = await fuentes(doc);
  const paginas = [doc.addPage(CARTA), doc.addPage(CARTA)];
  encabezado(
    paginas[0],
    f,
    'International application — patient (DEMO)',
    'Fictitious template for testing only. It is not an official Shriners form.',
  );
  encabezado(
    paginas[1],
    f,
    'International application — medical information (DEMO)',
    'Information reported by the family. The app does not make diagnoses.',
  );
  const form = doc.getForm();
  for (const c of CAMPOS_INTERNACIONAL) {
    const pagina = paginas[c.p - 1];
    const r = rectangulo(c);
    if (c.tipo === 'casilla') {
      if (c.etiqueta)
        pagina.drawText(c.etiqueta, { x: 50, y: fila(c.i) + 4, size: 10, font: f.normal });
      form
        .createCheckBox(c.nombre)
        .addToPage(pagina, { x: r.x, y: r.y, width: r.ancho, height: r.alto });
      pagina.drawText(c.opcion, { x: r.x + 20, y: fila(c.i) + 3, size: 10, font: f.normal });
      continue;
    }
    pagina.drawText(c.etiqueta, { x: 50, y: fila(c.i) + 4, size: 10, font: f.normal });
    const campo = form.createTextField(c.nombre);
    if (c.multilinea) campo.enableMultiline();
    campo.addToPage(pagina, { x: r.x, y: r.y, width: r.ancho, height: r.alto });
    campo.setFontSize(9);
  }
  paginas[1].drawText('Parent / guardian signature (signed by hand, never filled by the system):', {
    x: 50,
    y: 160,
    size: 10,
    font: f.normal,
  });
  paginas[1].drawLine({ start: { x: 50, y: 130 }, end: { x: 330, y: 130 }, thickness: 1 });
  return Buffer.from(await doc.save());
}

// --- MEXICO: "escaneado" sin campos, se escribe por coordenadas

/** Renglones del formulario de México: etiqueta, origen y dónde se escribe. */
const RENGLONES_MEXICO = Object.freeze([
  { p: 1, i: 0, etiqueta: 'Nombre completo del paciente:', origen: 'paciente.nombreCompleto' },
  {
    p: 1,
    i: 1,
    etiqueta: 'Fecha de nacimiento (DD/MM/AAAA):',
    origen: 'paciente.fechaNacimiento',
    tipo: 'fecha',
    formato: 'DD/MM/AAAA',
  },
  {
    p: 1,
    i: 2,
    etiqueta: 'Sexo:',
    opcion: 'F',
    x: 232,
    origen: 'paciente.sexo',
    tipo: 'casilla',
    valor: 'femenino',
  },
  { p: 1, i: 2, opcion: 'M', x: 302, origen: 'paciente.sexo', tipo: 'casilla', valor: 'masculino' },
  { p: 1, i: 3, etiqueta: 'Municipio:', origen: 'paciente.municipio' },
  { p: 1, i: 4, etiqueta: 'Departamento:', origen: 'paciente.departamento' },
  { p: 1, i: 5, etiqueta: 'Dirección:', origen: 'paciente.direccion', ancho: 330 },
  { p: 1, i: 6, etiqueta: 'Nombre del responsable:', origen: 'tutorResponsable.nombreCompleto' },
  { p: 1, i: 7, etiqueta: 'Parentesco:', origen: 'tutorResponsable.parentesco' },
  { p: 1, i: 8, etiqueta: 'Teléfono del responsable:', origen: 'tutorResponsable.telefono' },
  { p: 1, i: 9, etiqueta: 'Código del caso (Vanguardia):', origen: 'solicitud.codigo' },
  {
    p: 2,
    i: 0,
    etiqueta: 'Diagnóstico referido por la familia:',
    origen: 'seccion.informacion_medica./diagnostico',
    ancho: 330,
  },
  {
    p: 2,
    i: 1,
    etiqueta: 'Atención solicitada:',
    origen: 'seccion.informacion_medica./atencionSolicitada',
  },
  {
    p: 2,
    i: 2,
    etiqueta: 'Fecha de inicio:',
    origen: 'seccion.informacion_medica./fechaInicio',
    tipo: 'fecha',
    formato: 'DD/MM/AAAA',
  },
  {
    p: 2,
    i: 3,
    etiqueta: '¿Usa medicamentos?',
    origen: 'seccion.medicamentos_alergias./usaMedicamentos',
  },
  { p: 2, i: 4, etiqueta: 'Alergias:', origen: 'seccion.medicamentos_alergias./alergias' },
  { p: 2, i: 5, etiqueta: 'Médico tratante:', origen: 'profesional.nombre' },
  { p: 2, i: 6, etiqueta: 'Teléfono del médico:', origen: 'profesional.telefono' },
  {
    p: 2,
    i: 7,
    etiqueta: 'Autoriza divulgar información médica:',
    origen: 'consentimiento.divulgacion_informacion_medica.decision',
  },
]);

const X_TEXTO_MEXICO = 230;

const MAPA_MEXICO = Object.freeze(
  RENGLONES_MEXICO.map((r) => ({
    destinoCoordenadas: {
      pagina: r.p,
      x: r.x ?? X_TEXTO_MEXICO,
      y: fila(r.i) + 3,
      tamano: 10,
      ...(r.tipo === 'casilla' ? {} : { ancho: r.ancho ?? 330 }),
    },
    origen: r.origen,
    tipo: r.tipo ?? 'texto',
    ...(r.formato ? { formato: r.formato } : {}),
    ...(r.valor !== undefined ? { valor: r.valor } : {}),
  })),
);

/** PDF del formulario de México ficticio: 2 páginas "escaneadas" (fondo y trazos, sin campos). */
async function pdfMexico() {
  const doc = await PDFDocument.create();
  doc.setTitle(`${AVISO_PLANTILLA} — Formulario México (ficticio)`);
  doc.setProducer('Vanguardia (semilla de demostración)');
  const f = await fuentes(doc);
  const titulos = [
    [
      'Solicitud de atención — datos generales (DEMO)',
      'Plantilla ficticia para pruebas. No es un formulario oficial de Shriners México.',
    ],
    [
      'Solicitud de atención — información médica (DEMO)',
      'Lo que cuenta la familia. La app no determina diagnósticos.',
    ],
  ];
  const paginas = titulos.map(([titulo, subtitulo]) => {
    const pagina = doc.addPage(CARTA);
    // Fondo tenue, como una hoja escaneada.
    pagina.drawRectangle({
      x: 0,
      y: 0,
      width: CARTA[0],
      height: CARTA[1],
      color: rgb(0.97, 0.96, 0.93),
    });
    encabezado(pagina, f, titulo, subtitulo);
    return pagina;
  });
  for (const r of RENGLONES_MEXICO) {
    const pagina = paginas[r.p - 1];
    const y = fila(r.i);
    if (r.etiqueta) pagina.drawText(r.etiqueta, { x: 50, y: y + 3, size: 10, font: f.normal });
    if (r.tipo === 'casilla') {
      // Recuadro de la casilla: el paquete escribe una X dentro si corresponde.
      pagina.drawRectangle({
        x: r.x - 3,
        y,
        width: 13,
        height: 13,
        borderWidth: 0.8,
        borderColor: rgb(0, 0, 0),
      });
      pagina.drawText(r.opcion, { x: r.x + 16, y: y + 3, size: 10, font: f.normal });
    } else {
      pagina.drawLine({
        start: { x: X_TEXTO_MEXICO - 4, y },
        end: { x: 565, y },
        thickness: 0.6,
        color: rgb(0.4, 0.4, 0.4),
      });
    }
  }
  paginas[1].drawText('Firma del responsable (se firma a mano; el sistema nunca la rellena):', {
    x: 50,
    y: 230,
    size: 10,
    font: f.normal,
  });
  paginas[1].drawLine({ start: { x: 50, y: 200 }, end: { x: 330, y: 200 }, thickness: 1 });
  return Buffer.from(await doc.save());
}

/** Definición de las 2 plantillas (sin PDF). */
const PLANTILLAS = Object.freeze([
  {
    codigo: CODIGOS.INTERNACIONAL,
    nombre: 'DEMO — Solicitud internacional (plantilla ficticia, no oficial)',
    paquete: 'INTERNACIONAL',
    metodo: 'campo',
    mapaCampos: MAPA_INTERNACIONAL,
    zonasOcr: ZONAS_INTERNACIONAL,
    orden: 10,
    crearPdf: pdfInternacional,
    tipoDocumento: TIPO_DOCUMENTO_OCR,
  },
  {
    codigo: CODIGOS.MEXICO,
    nombre: 'DEMO — Formulario México (plantilla ficticia, no oficial)',
    paquete: 'MEXICO',
    metodo: 'coordenadas',
    mapaCampos: MAPA_MEXICO,
    zonasOcr: [],
    orden: 10,
    crearPdf: pdfMexico,
  },
]);

/**
 * Crea las plantillas de demostración que falten y vincula `solicitud_internacional` a la
 * internacional (solo si ese tipo no tiene ya una plantilla). Idempotente.
 * @param {{ queryInterface: import('sequelize').QueryInterface,
 *   transaction: import('sequelize').Transaction, subidoPor?: string | null, claves?: string[] }} p
 * @returns {Promise<{ creadas: string[], omitidas: string[] }>}
 */
async function sembrarPlantillasDemo({ queryInterface, transaction, subidoPor = null, claves }) {
  const consultar = (sql, replacements) =>
    queryInterface.sequelize.query(sql, { replacements, transaction, type: 'SELECT' });
  const creadas = [];
  const omitidas = [];
  for (const p of PLANTILLAS) {
    const [existe] = await consultar(
      'SELECT id FROM plantillas_formulario WHERE codigo = :codigo',
      {
        codigo: p.codigo,
      },
    );
    const [oficial] = await consultar(
      `SELECT id FROM plantillas_formulario
        WHERE paquete = :paquete AND activa AND codigo NOT IN (:demo)`,
      { paquete: p.paquete, demo: Object.values(CODIGOS) },
    );
    if (existe || oficial) {
      omitidas.push(p.codigo);
      continue;
    }
    const archivoId = await guardarArchivoDemo({
      queryInterface,
      transaction,
      buffer: await p.crearPdf(),
      mime: 'application/pdf',
      carpeta: 'plantillas',
      subidoPor,
      claves,
    });
    const [{ id }] = await consultar(
      `INSERT INTO plantillas_formulario
         (codigo, nombre, version, paquete, archivo_pdf_id, mapa_campos, metodo, zonas_ocr, orden, activa)
       VALUES (:codigo, :nombre, 1, :paquete, :archivoId, CAST(:mapa AS jsonb), :metodo,
               CAST(:zonas AS jsonb), :orden, true)
       RETURNING id`,
      {
        codigo: p.codigo,
        nombre: p.nombre,
        paquete: p.paquete,
        archivoId,
        mapa: JSON.stringify(p.mapaCampos),
        metodo: p.metodo,
        zonas: JSON.stringify(p.zonasOcr),
        orden: p.orden,
      },
    );
    if (p.tipoDocumento) {
      await queryInterface.sequelize.query(
        `UPDATE tipos_documento SET plantilla_id = :id, updated_at = now()
          WHERE codigo = :tipo AND plantilla_id IS NULL`,
        { replacements: { id, tipo: p.tipoDocumento }, transaction },
      );
    }
    creadas.push(p.codigo);
  }
  return { creadas, omitidas };
}

module.exports = {
  AVISO_PLANTILLA,
  CODIGOS,
  PLANTILLAS,
  TIPO_DOCUMENTO_OCR,
  MAPA_INTERNACIONAL,
  ZONAS_INTERNACIONAL,
  MAPA_MEXICO,
  pdfInternacional,
  pdfMexico,
  sembrarPlantillasDemo,
};
