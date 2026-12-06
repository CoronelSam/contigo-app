'use strict';

// OCR real de punta a punta: el voluntario sube en jornada la foto de un formulario ficticio, la
// cola corre Tesseract y la extracción queda por confirmar con lo que dice la imagen. Usa las
// zonas de la plantilla de demostración. Lento y necesita los datos de idioma de Tesseract
// (OCR_TESSERACT_DATOS o la descarga del CDN de Tesseract.js). Se corre a pedido:
//   OCR_PROBAR_TESSERACT=1 pnpm test -- tesseract-punta-a-punta

const crypto = require('node:crypto');
const sharp = require('sharp');
const f = require('../../../../test/factories');
const { limpiarBase } = require('../../../../test/helpers/db');
const { api } = require('../../../../test/helpers/app');
const { tokenPara } = require('../../../../test/helpers/auth');
const cola = require('../../../core/cola');
const eventos = require('../../../core/eventos');
const simulado = require('../motores/simulado');
const tesseract = require('../motores/tesseract');
const { PLANTILLAS } = require('../../../db/semillas/demo-plantillas');
const { plantillaPara } = require('./ayudantes');

const conTesseract = process.env.OCR_PROBAR_TESSERACT === '1' ? describe : describe.skip;

// Carta a 150 ppp, como una foto recortada de la hoja.
const ANCHO = 1275;
const ALTO = 1650;

const ESCRITO = Object.freeze({
  diagnostico: 'Diagnóstico ficticio de prueba',
  fecha_inicio: '03/15/2024',
  atencion_solicitada: 'escoliosis',
  peso_nacer: '3.2',
  alergias: 'no',
});
const MARCADA = 'tipo_parto_cesarea';

/** Página JPEG con el texto de cada zona dentro de su caja y una casilla marcada con X. */
function pagina(numero, zonas) {
  const partes = [
    `<text x="80" y="90" font-family="Arial, Helvetica, sans-serif" font-size="30">` +
      `DEMO — FORMULARIO FICTICIO, NO OFICIAL · ${numero}</text>`,
  ];
  for (const z of zonas.filter((zona) => zona.pagina === numero)) {
    const [x, y, w, h] = [
      z.caja.x * ANCHO,
      z.caja.y * ALTO,
      z.caja.ancho * ANCHO,
      z.caja.alto * ALTO,
    ];
    if (z.tipo === 'casilla') {
      partes.push(
        `<rect x="${x + 2}" y="${y + 2}" width="${w - 4}" height="${h - 4}" fill="none" stroke="#000" stroke-width="2"/>`,
      );
      if (z.campo === MARCADA) {
        partes.push(
          `<path d="M${x + 4} ${y + 4} L${x + w - 4} ${y + h - 4} M${x + w - 4} ${y + 4} L${x + 4} ${y + h - 4}" stroke="#000" stroke-width="5"/>`,
        );
      }
      continue;
    }
    const fuente = Math.min(34, Math.round(h * 0.7));
    partes.push(
      `<text x="${x + 6}" y="${y + Math.min(h, fuente * 1.25)}" ` +
        `font-family="Arial, Helvetica, sans-serif" font-size="${fuente}">${ESCRITO[z.campo]}</text>`,
    );
  }
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${ANCHO}" height="${ALTO}">${partes.join('')}</svg>`;
  return sharp({ create: { width: ANCHO, height: ALTO, channels: 3, background: '#fbfaf6' } })
    .composite([{ input: Buffer.from(svg) }])
    .jpeg({ quality: 88 })
    .toBuffer();
}

const con = (req, token) =>
  req.set('Authorization', `Bearer ${token}`).set('Idempotency-Key', crypto.randomUUID());

conTesseract('OCR con Tesseract de punta a punta', () => {
  beforeEach(async () => {
    await limpiarBase();
    cola.vaciar();
  });

  afterEach(async () => {
    await eventos.esperarEventos();
    jest.restoreAllMocks();
  });

  test('lee el formulario de demostración y deja la extracción por confirmar', async () => {
    // Las pruebas fuerzan OCR_PROVEEDOR=simulado: el motor simulado delega en el real.
    jest.spyOn(simulado, 'procesar').mockImplementation((entrada) => tesseract.procesar(entrada));
    const { zonasOcr } = PLANTILLAS.find((p) => p.zonasOcr.length);
    await plantillaPara('radiografias_informes', zonasOcr);

    const familia = await f.crearFamilia();
    const solicitud = await f.crearSolicitud({
      paciente: familia.paciente,
      estado: 'CAPTURA',
      modalidad: 'fotos',
    });
    const voluntario = await f.crearUsuario({ rol: 'voluntario' });
    await f.crearAsignacion({ solicitud, voluntario });
    const token = await tokenPara(voluntario);

    const creado = await con(api().post(`/api/v1/solicitudes/${solicitud.id}/documentos`), token)
      .send({
        tipoDocumentoId: await f.idTipoDocumento('radiografias_informes'),
        origen: 'jornada',
      })
      .expect(201);
    for (const n of [1, 2]) {
      await con(api().post(`/api/v1/documentos/${creado.body.id}/paginas`), token)
        .attach('archivo', await pagina(n, zonasOcr), `pagina-${n}.jpg`)
        .expect(201);
    }
    await con(api().post(`/api/v1/documentos/${creado.body.id}/finalizar`), token)
      .send({ paginasDeclaradas: 2 })
      .expect(200);
    await cola.procesarPendientes();

    const documento = await con(api().get(`/api/v1/documentos/${creado.body.id}`), token).expect(
      200,
    );
    expect(documento.body.extraccion).toMatchObject({ estado: 'por_confirmar', progreso: 100 });
    const { body: extraccion } = await con(
      api().get(`/api/v1/extracciones/${documento.body.extraccion.id}`),
      token,
    ).expect(200);
    expect(extraccion.error).toBeNull();
    const leido = Object.fromEntries(extraccion.campos.map((c) => [c.campo, c]));

    expect(leido.diagnostico.valorLeido).toMatch(/ficticio de prueba/i);
    expect(leido.fecha_inicio.valorLeido).toBe('03/15/2024');
    expect(leido.atencion_solicitada.valorLeido).toBe('escoliosis');
    // El punto decimal es lo más frágil: según cómo se dibuje, Tesseract lee "3.2" o "32" con
    // confianza 0.8. Si se pierde, el formulario no acepta 32 kg y el campo sale dudoso.
    expect(leido.peso_nacer.valorLeido).toMatch(/^3[.,]?2$/);
    const peso = leido.peso_nacer;
    expect(peso.valorLeido !== '32' || peso.motivoDudoso === 'MUY_GRANDE').toBe(true);
    expect(leido.alergias.valorLeido).toBe('no');
    expect(leido.tipo_parto_cesarea.valorLeido).toBe('true');
    expect(leido.tipo_parto_vaginal.valorLeido).toBe('false');
    expect(leido.tipo_parto_no_se.valorLeido).toBe('false');
    for (const c of extraccion.campos) {
      expect({ campo: c.campo, confianza: c.confianza }).toEqual({
        campo: c.campo,
        confianza: expect.any(Number),
      });
    }
    expect(extraccion.confianzaPromedio).toBeGreaterThan(extraccion.umbralConfianza);
  }, 180_000);
});
