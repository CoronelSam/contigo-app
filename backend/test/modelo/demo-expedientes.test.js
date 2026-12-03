'use strict';

// Datos de demostración completos: plantillas ficticias que el generador de paquetes y el OCR
// aceptan, secciones que pasan los JSON Schema, expedientes coherentes con el estado de cada caso,
// idempotencia y limpieza (`quitarDemo` + `borrarObjetosDemo`). Corre con el almacenamiento en
// memoria (test/setup-env.js).

const fsp = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const { PDFDocument } = require('pdf-lib');
const db = require('../../src/models');
const f = require('../factories');
const cola = require('../../src/core/cola');
const almacenamiento = require('../../src/core/almacenamiento');
const { estadoExpediente } = require('../../src/core/expediente');
const { limpiarBase } = require('../helpers/db');
const { sembrarDemo, quitarDemo, CASOS } = require('../../src/db/semillas/demo');
const { CODIGOS, TIPO_DOCUMENTO_OCR } = require('../../src/db/semillas/demo-plantillas');
const { EXPEDIENTES } = require('../../src/db/semillas/demo-expedientes');
const {
  PREFIJO,
  borrarObjetosDemo,
  imagenDemo,
  leerObjetoDemo,
} = require('../../src/db/semillas/demo-archivos');
const { validarSeccion } = require('../../src/modules/solicitudes/esquemas');
const { esquemaMapaCampos } = require('../../src/modules/paquetes/mapa');
const { inspeccionar } = require('../../src/modules/paquetes/pdf');
const { problemasContraPdf } = require('../../src/modules/paquetes/plantillas.service');
const { esquemaZonasOcr, encolarExtraccion } = require('../../src/modules/ocr/contratos');
const { analizarCaso, estadoSegun } = require('../../src/modules/voluntario/estado');

const { sequelize } = db;
const CONTRASENA = 'ContrasenaDemo-123';

async function sembrar() {
  const claves = [];
  const resultado = await sequelize.transaction((transaction) =>
    sembrarDemo({
      queryInterface: sequelize.getQueryInterface(),
      transaction,
      contrasena: CONTRASENA,
      claves,
    }),
  );
  return { ...resultado, claves };
}

const quitar = () =>
  sequelize.transaction((transaction) =>
    quitarDemo({ queryInterface: sequelize.getQueryInterface(), transaction }),
  );

/** Solicitud de un niño demo por su nombre (las llaves de EXPEDIENTES). */
const casoDe = (nombres) =>
  db.Solicitud.findOne({ include: [{ association: 'paciente', where: { nombres } }] });

/** Conteo de todo lo que crea la semilla. */
async function conteo() {
  const modelos = [
    'Usuario',
    'Solicitud',
    'SolicitudSeccion',
    'Documento',
    'DocumentoPagina',
    'Consentimiento',
    'ProfesionalSalud',
    'Asignacion',
    'DerivacionLocal',
    'ProveedorLocal',
    'PaquetePdf',
    'Envio',
    'PlantillaFormulario',
    'Archivo',
    'HistorialEstado',
  ];
  const conteos = await Promise.all(modelos.map((m) => db[m].count()));
  return Object.fromEntries(modelos.map((m, i) => [m, conteos[i]]));
}

const tipoOcr = () => db.TipoDocumento.findOne({ where: { codigo: TIPO_DOCUMENTO_OCR } });

describe('datos de demostración: contenido', () => {
  beforeAll(async () => {
    await limpiarBase();
    await sembrar();
  });

  test('las dos plantillas son ficticias y válidas para el generador y el OCR', async () => {
    for (const [paquete, codigo] of Object.entries(CODIGOS)) {
      const plantilla = await db.PlantillaFormulario.findOne({ where: { codigo } });
      expect(plantilla).not.toBeNull();
      expect([plantilla.paquete, plantilla.activa]).toEqual([paquete, true]);
      expect(plantilla.nombre).toMatch(/DEMO/);
      expect(esquemaMapaCampos.safeParse(plantilla.mapaCampos).success).toBe(true);
      expect(esquemaZonasOcr.safeParse(plantilla.zonasOcr).success).toBe(true);

      const archivo = await db.Archivo.findByPk(plantilla.archivoPdfId);
      expect(archivo.clave.startsWith(`${PREFIJO}/`)).toBe(true);
      const bytes = await leerObjetoDemo(archivo.clave);
      expect(bytes.length).toBe(Number(archivo.bytes));
      // Los campos y las coordenadas del mapa existen en el PDF guardado (como al registrarla).
      expect(problemasContraPdf(plantilla, await inspeccionar(bytes))).toEqual({});
      const doc = await PDFDocument.load(bytes);
      expect(doc.getTitle()).toMatch(/DEMO — PLANTILLA FICTICIA, NO OFICIAL/);
      expect(doc.getPageCount()).toBeLessThanOrEqual(3);
    }
    const internacional = await db.PlantillaFormulario.findOne({
      where: { codigo: CODIGOS.INTERNACIONAL },
    });
    expect(internacional.zonasOcr.length).toBeGreaterThan(0);
    expect((await tipoOcr()).plantillaId).toBe(internacional.id);
  });

  test('las secciones pasan los JSON Schema con el estado que tienen guardado', async () => {
    for (const [nombres, def] of Object.entries(EXPEDIENTES)) {
      const solicitud = await casoDe(nombres);
      const filas = await db.SolicitudSeccion.findAll({ where: { solicitudId: solicitud.id } });
      expect(filas.map((s) => s.seccion).sort()).toEqual(Object.keys(def.secciones).sort());
      for (const fila of filas) {
        const resultado = await validarSeccion(fila.seccion, fila.datos);
        expect({ seccion: fila.seccion, estado: resultado.estado }).toEqual({
          seccion: fila.seccion,
          estado: fila.estado,
        });
        expect(resultado.datos).toEqual(fila.datos);
      }
    }
  });

  test('cada expediente es coherente con el estado de su caso', async () => {
    expect(Object.keys(EXPEDIENTES).sort()).toEqual(CASOS.map((c) => c.nombres).sort());
    const faltantes = {};
    for (const [nombres, def] of Object.entries(EXPEDIENTES)) {
      const solicitud = await casoDe(nombres);
      expect(solicitud.estado).toBe(def.estado);
      const expediente = await estadoExpediente(solicitud.id);
      faltantes[nombres] = expediente.faltantes.map((x) => `${x.tipo}:${x.codigo}:${x.motivo}`);

      // La asignación del voluntario tiene el estado que calcula la regla del agente 08.
      const asignacion = await db.Asignacion.findOne({
        where: { solicitudId: solicitud.id, activa: true },
      });
      if (def.asignacion) {
        expect(asignacion.estado).toBe(def.asignacion);
        expect(estadoSegun(await analizarCaso(solicitud.id))).toBe(def.asignacion);
      }
    }
    // Ana (BORRADOR) va a medias; Luis (CAPTURA) tiene fotos sin validar y lo demás pendiente.
    expect(faltantes['Ana Demo']).toEqual(
      expect.arrayContaining([
        'seccion:informacion_medica:incompleta',
        'documento:fotos_condicion:falta',
      ]),
    );
    expect(faltantes['Luis Demo']).toContain('documento:fotos_condicion:sin_validar');
    // Sofía (EN_REVISION): solo faltan validar sus documentos capturados.
    expect(faltantes['Sofía Demo'].sort()).toEqual([
      'documento:certificacion_medica:sin_validar',
      'documento:fotos_condicion:sin_validar',
      'documento:radiografias_informes:sin_validar',
    ]);
    // Mateo listo para decidir la ruta; Valeria derivada; Diego enviado: nada pendiente.
    expect(faltantes['Mateo Demo']).toEqual([]);
    expect(faltantes['Valeria Demo']).toEqual([]);
    expect(faltantes['Diego Demo']).toEqual([]);
  });

  test('Sofía tiene profesional con teléfono, textos abiertos y hojas firmadas vinculadas', async () => {
    const sofia = await casoDe('Sofía Demo');
    const profesional = await db.ProfesionalSalud.findOne({ where: { solicitudId: sofia.id } });
    expect(profesional.telefono).toMatch(/^\+504\d{8}$/);
    const consentimientos = await db.Consentimiento.findAll({ where: { solicitudId: sofia.id } });
    expect(consentimientos).toHaveLength(4);
    for (const c of consentimientos) {
      expect(c.textoId).not.toBeNull();
      expect(c.textoAbiertoEn).not.toBeNull();
      if (c.decision === 'acepta' && c.documentoFirmadoId) {
        const hoja = await db.Documento.findByPk(c.documentoFirmadoId);
        expect([hoja.solicitudId, hoja.estado, c.estadoFirma]).toEqual([
          sofia.id,
          'VALIDADO',
          'firmado',
        ]);
      }
    }
  });

  test('Valeria tiene su derivación local y Diego su paquete final y su envío', async () => {
    const valeria = await casoDe('Valeria Demo');
    const derivacion = await db.DerivacionLocal.findOne({ where: { solicitudId: valeria.id } });
    expect(derivacion).not.toBeNull();

    const diego = await casoDe('Diego Demo');
    const paquete = await db.PaquetePdf.findOne({ where: { solicitudId: diego.id } });
    expect([paquete.tipo, paquete.estado, paquete.paquete]).toEqual([
      'final',
      'listo',
      'INTERNACIONAL',
    ]);
    expect(paquete.plantillasUsadas[0].codigo).toBe(CODIGOS.INTERNACIONAL);
    expect(paquete.revisadoPor).not.toBeNull();
    const archivo = await db.Archivo.findByPk(paquete.archivoId);
    const pdf = await PDFDocument.load(await leerObjetoDemo(archivo.clave));
    expect(pdf.getPageCount()).toBe(paquete.numeroPaginas);
    const envio = await db.Envio.findOne({ where: { solicitudId: diego.id } });
    expect(envio.paquetePdfId).toBe(paquete.id);
  });

  test('todos los archivos están guardados bajo demo/', async () => {
    for (const archivo of await db.Archivo.findAll()) {
      expect(archivo.clave.startsWith(`${PREFIJO}/`)).toBe(true);
      expect((await leerObjetoDemo(archivo.clave)).length).toBe(Number(archivo.bytes));
    }
  });

  test('capturar la solicitud internacional dispara el OCR con la plantilla demo', async () => {
    const mateo = await casoDe('Mateo Demo');
    const documento = await f.crearDocumento({
      solicitud: mateo,
      tipo: TIPO_DOCUMENTO_OCR,
      paginas: 0,
      paginasDeclaradas: 2,
    });
    for (const orden of [1, 2]) {
      const buffer = await imagenDemo({
        titulo: 'Solicitud internacional',
        pagina: orden,
        total: 2,
      });
      const clave = `pruebas/ocr-demo-${orden}.png`;
      await almacenamiento.subirObjeto({ clave, cuerpo: buffer, mime: 'image/png' });
      const archivo = await f.crearArchivo({ clave, mime: 'image/png', bytes: buffer.length });
      await db.DocumentoPagina.create({ documentoId: documento.id, orden, archivoId: archivo.id });
    }
    const extraccion = await sequelize.transaction((transaction) =>
      encolarExtraccion({ documentoId: documento.id, transaction }),
    );
    expect(extraccion).not.toBeNull();
    const internacional = await db.PlantillaFormulario.findOne({
      where: { codigo: CODIGOS.INTERNACIONAL },
    });
    expect(extraccion.plantillaId).toBe(internacional.id);

    await cola.procesarPendientes();
    await extraccion.reload();
    expect(extraccion.estado).toBe('por_confirmar');
    const campos = await db.CampoExtraido.count({ where: { extraccionId: extraccion.id } });
    expect(campos).toBe(internacional.zonasOcr.length);
  });
});

describe('datos de demostración: idempotencia y limpieza', () => {
  beforeEach(() => limpiarBase());

  test('una segunda carga no duplica nada ni sube archivos', async () => {
    const primera = await sembrar();
    expect(primera.creado).toBe(true);
    expect(primera.claves.length).toBe(await db.Archivo.count());
    const antes = await conteo();

    const segunda = await sembrar();
    expect(segunda).toEqual({ creado: false, claves: [] });
    expect(await conteo()).toEqual(antes);
  });

  test('quitarDemo borra lo sembrado y devuelve sus archivos; se puede volver a sembrar', async () => {
    const tiposAntes = await db.TipoDocumento.count();
    await sembrar();
    const antes = await conteo();
    const claves = (await db.Archivo.findAll()).map((a) => a.clave);

    const objetos = await quitar();
    expect([...objetos.claves].sort()).toEqual([...claves].sort());
    expect(Object.values(await conteo()).every((n) => n === 0)).toBe(true);
    expect(await db.TipoDocumento.count()).toBe(tiposAntes);
    expect((await tipoOcr()).plantillaId).toBeNull();
    // Con el almacenamiento en memoria no hay nada que borrar del disco.
    await expect(borrarObjetosDemo(objetos)).resolves.toEqual({
      proveedor: 'memoria',
      borrados: 0,
    });

    expect((await sembrar()).creado).toBe(true);
    expect(await conteo()).toEqual(antes);
  });

  test('quitarDemo no borra nada si un dato real depende de un usuario demo', async () => {
    await sembrar();
    const coordinador = await db.Usuario.findOne({
      where: { correo: 'coordinador.demo@vanguardia.test' },
    });
    await f.crearSolicitud({ estado: 'EN_REVISION', coordinadorId: coordinador.id });
    const antes = await conteo();
    await expect(quitar()).rejects.toThrow(/pnpm db:reset/);
    expect(await conteo()).toEqual(antes);
  });

  test('no agrega la plantilla demo si ya hay una plantilla real activa para ese paquete', async () => {
    const pdf = await PDFDocument.create();
    pdf.addPage([612, 792]);
    const bytes = Buffer.from(await pdf.save());
    const clave = 'pruebas/plantilla-real.pdf';
    await almacenamiento.subirObjeto({ clave, cuerpo: bytes, mime: 'application/pdf' });
    const archivo = await f.crearArchivo({ clave, mime: 'application/pdf', bytes: bytes.length });
    const real = await f.crearPlantilla({ archivoPdfId: archivo.id, paquete: 'INTERNACIONAL' });
    await db.TipoDocumento.update(
      { plantillaId: real.id },
      { where: { codigo: TIPO_DOCUMENTO_OCR } },
    );

    await sembrar();
    expect(await db.PlantillaFormulario.count({ where: { codigo: CODIGOS.INTERNACIONAL } })).toBe(
      0,
    );
    expect(await db.PlantillaFormulario.count({ where: { codigo: CODIGOS.MEXICO } })).toBe(1);
    expect((await tipoOcr()).plantillaId).toBe(real.id);
  });
});

describe('borrarObjetosDemo con almacenamiento en disco', () => {
  let base;
  beforeEach(async () => {
    base = await fsp.mkdtemp(path.join(os.tmpdir(), 'vanguardia-demo-'));
  });
  afterEach(() => fsp.rm(base, { recursive: true, force: true }));

  const existe = (ruta) =>
    fsp.access(ruta).then(
      () => true,
      () => false,
    );

  test('borra las claves y carpetas indicadas sin salir de la raíz', async () => {
    const raiz = path.join(base, 'almacen');
    const escribir = async (relativa) => {
      const ruta = path.join(raiz, relativa);
      await fsp.mkdir(path.dirname(ruta), { recursive: true });
      await fsp.writeFile(ruta, 'x');
    };
    await escribir('demo/documentos/a.png');
    await escribir('demo/documentos/a.png.meta.json');
    await escribir('paquetes/paginas/p1/1.png');
    await escribir('otros/b.png');
    await fsp.writeFile(path.join(base, 'fuera.png'), 'x');

    const resultado = await borrarObjetosDemo(
      { claves: ['demo/documentos/a.png', '../fuera.png'], carpetas: ['paquetes/paginas/p1'] },
      { proveedor: 'disco', directorio: raiz },
    );
    expect(resultado).toEqual({ proveedor: 'disco', borrados: 1 });
    expect(await existe(path.join(raiz, 'demo'))).toBe(false);
    expect(await existe(path.join(raiz, 'paquetes'))).toBe(false);
    expect(await existe(path.join(raiz, 'otros/b.png'))).toBe(true);
    expect(await existe(path.join(base, 'fuera.png'))).toBe(true);
    expect(await existe(raiz)).toBe(true);
  });
});
