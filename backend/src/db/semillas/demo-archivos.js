'use strict';

// Archivos de los datos de demostración: SOLO desarrollo. Se guardan con el mismo almacenamiento
// que usan la API y el worker (core/almacenamiento) y se registran en `archivos` con
// queryInterface, igual que el resto de la semilla. Todas las claves empiezan por `demo/`.
//
// Las páginas de documentos se generan aquí (imágenes con sharp y PDF con pdf-lib) y llevan un
// texto grande que dice que son ficticias.

const crypto = require('node:crypto');
const fsp = require('node:fs/promises');
const path = require('node:path');
const sharp = require('sharp');
const { PDFDocument, StandardFonts, rgb, degrees } = require('pdf-lib');
const almacenamiento = require('../../core/almacenamiento');
const { config } = require('../../config/env');

const PREFIJO = 'demo';
const ROJO = rgb(0.78, 0.05, 0.05);
const GRIS = rgb(0.35, 0.35, 0.35);
const AVISO = 'DEMO — DOCUMENTO FICTICIO, SIN VALOR';

const EXTENSION = Object.freeze({
  'application/pdf': 'pdf',
  'image/png': 'png',
  'image/jpeg': 'jpg',
});

/**
 * Sube un archivo al almacenamiento activo y crea su fila en `archivos`.
 * @param {{ queryInterface: import('sequelize').QueryInterface,
 *   transaction: import('sequelize').Transaction, buffer: Buffer, mime: string, carpeta: string,
 *   subidoPor?: string | null, claves?: string[] }} p `claves` acumula lo subido (para limpiar si
 *   la transacción falla).
 * @returns {Promise<string>} id del archivo.
 */
async function guardarArchivoDemo({
  queryInterface,
  transaction,
  buffer,
  mime,
  carpeta,
  subidoPor = null,
  claves,
}) {
  const id = crypto.randomUUID();
  const clave = `${PREFIJO}/${carpeta}/${id}.${EXTENSION[mime]}`;
  let ancho = null;
  let alto = null;
  if (mime.startsWith('image/')) ({ width: ancho, height: alto } = await sharp(buffer).metadata());
  await almacenamiento.subirObjeto({ clave, cuerpo: buffer, mime });
  claves?.push(clave);
  await queryInterface.bulkInsert(
    'archivos',
    [
      {
        id,
        clave,
        mime,
        bytes: buffer.length,
        sha256: crypto.createHash('sha256').update(buffer).digest('hex'),
        ancho,
        alto,
        subido_por: subidoPor,
      },
    ],
    { transaction },
  );
  return id;
}

/** Lee un objeto del almacenamiento activo. */
async function leerObjetoDemo(clave) {
  const flujo = await almacenamiento.leerObjeto(clave);
  const partes = [];
  for await (const parte of flujo) partes.push(Buffer.from(parte));
  return Buffer.concat(partes);
}

const escaparXml = (t) => String(t).replace(/[<>&"']/g, (c) => `&#${c.codePointAt(0)};`);

/**
 * "Foto" ficticia de una página de documento (PNG pequeño): borde rojo discontinuo y el aviso
 * DEMO. Si el sistema no tiene fuentes para el texto, el borde sigue marcándola como ficticia.
 * @param {{ titulo: string, pagina: number, total: number, tono?: number }} p
 */
async function imagenDemo({ titulo, pagina, total, tono = 0 }) {
  const fondo = `rgb(${252 - tono},${250 - tono},${242})`;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="600" height="800">
  <rect width="600" height="800" fill="${fondo}"/>
  <rect x="18" y="18" width="564" height="764" fill="none" stroke="#c00" stroke-width="6" stroke-dasharray="18 10"/>
  <text x="300" y="80" font-family="Helvetica, Arial, sans-serif" font-size="30" font-weight="bold" fill="#c00" text-anchor="middle">DEMO — DOCUMENTO FICTICIO</text>
  <text x="300" y="118" font-family="Helvetica, Arial, sans-serif" font-size="18" fill="#c00" text-anchor="middle">Sin valor clínico ni legal. Solo para pruebas.</text>
  <text x="300" y="190" font-family="Helvetica, Arial, sans-serif" font-size="24" fill="#333" text-anchor="middle">${escaparXml(titulo)}</text>
  <text x="300" y="226" font-family="Helvetica, Arial, sans-serif" font-size="18" fill="#555" text-anchor="middle">Página ${pagina} de ${total}</text>
  ${[0, 1, 2, 3, 4, 5, 6, 7]
    .map(
      (i) =>
        `<rect x="80" y="${290 + i * 48}" width="${440 - (i % 3) * 70}" height="14" fill="#d8d6cf"/>`,
    )
    .join('\n  ')}
  <text x="300" y="740" font-family="Helvetica, Arial, sans-serif" font-size="40" font-weight="bold" fill="#e6b3b3" text-anchor="middle">DEMO</text>
</svg>`;
  return sharp(Buffer.from(svg)).png({ compressionLevel: 9, palette: true }).toBuffer();
}

/** Escribe el aviso DEMO grande (cabecera y marca de agua) en una página de pdf-lib. */
function marcarPaginaDemo(pagina, fuente, fuenteNegrita, texto = AVISO) {
  const { width, height } = pagina.getSize();
  pagina.drawText('DEMO', {
    x: width * 0.18,
    y: height * 0.3,
    size: 150,
    font: fuenteNegrita,
    color: rgb(0.93, 0.8, 0.8),
    rotate: degrees(35),
    opacity: 0.5,
  });
  const tamano = 18;
  const ancho = fuenteNegrita.widthOfTextAtSize(texto, tamano);
  pagina.drawRectangle({
    x: 24,
    y: height - 52,
    width: width - 48,
    height: 32,
    borderColor: ROJO,
    borderWidth: 2,
  });
  pagina.drawText(texto, {
    x: (width - ancho) / 2,
    y: height - 42,
    size: tamano,
    font: fuenteNegrita,
    color: ROJO,
  });
  pagina.drawText('Documento generado por la semilla de demostración. No usar con datos reales.', {
    x: 36,
    y: 24,
    size: 8,
    font: fuente,
    color: GRIS,
  });
}

/**
 * PDF ficticio de una o más páginas (certificación médica, hoja de consentimiento firmada…).
 * Las "firmas" son solo el texto "Firma ficticia de demostración": nunca una firma real.
 * @param {{ titulo: string, lineas?: string[], paginas?: number }} p
 */
async function pdfDemo({ titulo, lineas = [], paginas = 1 }) {
  const doc = await PDFDocument.create();
  doc.setTitle(`DEMO — ${titulo}`);
  doc.setProducer('Vanguardia (semilla de demostración)');
  const fuente = await doc.embedFont(StandardFonts.Helvetica);
  const negrita = await doc.embedFont(StandardFonts.HelveticaBold);
  for (let n = 1; n <= paginas; n += 1) {
    const pagina = doc.addPage([612, 792]);
    marcarPaginaDemo(pagina, fuente, negrita);
    pagina.drawText(titulo, { x: 50, y: 690, size: 16, font: negrita, color: rgb(0, 0, 0) });
    lineas.forEach((linea, i) =>
      pagina.drawText(linea, { x: 50, y: 650 - i * 22, size: 11, font: fuente }),
    );
    pagina.drawText(`Página ${n} de ${paginas}`, { x: 500, y: 40, size: 9, font: fuente });
  }
  return Buffer.from(await doc.save());
}

/** Carpeta raíz del almacenamiento en disco, o null si el proveedor no es `disco`. */
function raizDisco(cfg = config().almacenamiento) {
  return cfg.proveedor === 'disco' ? path.resolve(cfg.directorio) : null;
}

/** Ruta en disco de una clave, sin salir de la raíz. */
function rutaSegura(raiz, clave) {
  const segmentos = String(clave).replace(/\/+$/, '').split('/');
  if (
    !segmentos.length ||
    segmentos.some((s) => !s || s === '.' || s === '..' || s.includes('\\'))
  ) {
    return null;
  }
  return path.join(raiz, ...segmentos);
}

/** Borra las carpetas vacías desde `carpeta` hacia arriba, sin tocar la raíz. */
async function podarVacias(raiz, carpeta) {
  let actual = carpeta;
  while (actual.startsWith(`${raiz}${path.sep}`)) {
    try {
      await fsp.rmdir(actual);
    } catch {
      return;
    }
    actual = path.dirname(actual);
  }
}

/**
 * Borra objetos del almacenamiento. Solo el proveedor `disco` permite borrar (el adaptador común no
 * tiene esa operación): con `memoria` no hace falta (vive en el proceso) y con `s3` los objetos
 * quedan en el bucket, privados y sin fila que los referencie.
 * @param {{ claves?: string[], carpetas?: string[] }} objetos `carpetas`: prefijos que se borran
 *   completos (por ejemplo, la caché de páginas de un paquete).
 * @param {{ proveedor: string, directorio: string }} [cfg] Por defecto, la configuración activa.
 * @returns {Promise<{ proveedor: string, borrados: number }>}
 */
async function borrarObjetosDemo({ claves = [], carpetas = [] }, cfg = config().almacenamiento) {
  const raiz = raizDisco(cfg);
  if (!raiz) return { proveedor: cfg.proveedor, borrados: 0 };
  let borrados = 0;
  for (const clave of claves) {
    const ruta = rutaSegura(raiz, clave);
    if (!ruta) continue;
    try {
      await fsp.rm(ruta);
      borrados += 1;
    } catch {
      // Ya no existía.
    }
    await fsp.rm(`${ruta}.meta.json`, { force: true });
    await podarVacias(raiz, path.dirname(ruta));
  }
  for (const carpeta of carpetas) {
    const ruta = rutaSegura(raiz, carpeta);
    if (!ruta) continue;
    await fsp.rm(ruta, { recursive: true, force: true });
    await podarVacias(raiz, path.dirname(ruta));
  }
  return { proveedor: cfg.proveedor, borrados };
}

module.exports = {
  PREFIJO,
  AVISO,
  guardarArchivoDemo,
  leerObjetoDemo,
  imagenDemo,
  pdfDemo,
  marcarPaginaDemo,
  borrarObjetosDemo,
};
