'use strict';

// Textos que ve la familia (notificaciones y correos, en es y en): ninguno confunde el envío a
// revisión con una aceptación clínica, ninguno promete plazos de atención y la ruta no se
// presenta como diagnóstico.

const { PLANTILLAS, TIPOS, renderizar } = require('../../src/core/notificaciones/plantillas');
const correo = require('../../src/core/correo/plantillas');
const { LISTA_ESTADOS_SOLICITUD } = require('../../src/core/estados/constantes');

const VARIABLES = {
  nombre: 'Niña',
  codigo: 'HN-0001',
  solicitudId: '00000000-0000-4000-8000-000000000000',
  rutaDecidida: 'INTERNACIONAL',
  paquete: 'INTERNACIONAL',
  fecha: '2026-12-01',
  hora: '09:30',
  proveedor: 'Clínica Ficticia',
  enlace: 'vanguardia://enlace-ficticio',
  rol: 'voluntario',
  minutos: 45,
  horas: 72,
};

/** Afirmaciones prohibidas. Una negación explícita ("no es una aceptación") está permitida. */
const ACEPTACION = /(acept|aprob|admit|accept|approv)/i;
const NEGACION = /(no es una aceptación|is not a medical acceptance|not an acceptance)/i;
const PLAZOS =
  /(\d+\s*(d[ií]as|days?|semanas?|weeks?|meses|months?)|en breve|pronto|soon|plazo|deadline|garantiz|guarante)/i;
const DIAGNOSTICO = /(diagn[oó]stic|diagnos)/i;

function textosNotificaciones() {
  const salida = [];
  for (const tipo of TIPOS) {
    for (const idioma of ['es', 'en']) {
      const estados = tipo === 'CAMBIO_ESTADO' ? LISTA_ESTADOS_SOLICITUD : [undefined];
      for (const estado of estados) {
        for (const resultado of ['informacion_adicional', 'aceptada', 'denegada']) {
          const t = renderizar(tipo, idioma, { ...VARIABLES, estado, resultado });
          salida.push({
            donde: `${tipo}${estado ? `/${estado}` : ''} ${idioma}`,
            texto: `${t.titulo} ${t.cuerpo}`,
          });
        }
      }
    }
  }
  return salida;
}

test('cada notificación existe en español e inglés y sus textos son distintos', () => {
  for (const tipo of TIPOS) {
    expect(typeof PLANTILLAS[tipo].es).toBe('function');
    expect(typeof PLANTILLAS[tipo].en).toBe('function');
    const es = renderizar(tipo, 'es', VARIABLES);
    const en = renderizar(tipo, 'en', VARIABLES);
    expect(es.titulo).not.toBe(en.titulo);
  }
});

test('ninguna notificación anuncia una aceptación clínica, promete plazos ni habla de diagnóstico', () => {
  const malos = textosNotificaciones().filter(
    ({ texto }) =>
      (ACEPTACION.test(texto) && !NEGACION.test(texto)) ||
      PLAZOS.test(texto) ||
      DIAGNOSTICO.test(texto),
  );
  expect(malos).toEqual([]);
});

test('el aviso del envío a revisión aclara que no es una aceptación médica', () => {
  expect(renderizar('SOLICITUD_ENVIADA', 'es', VARIABLES).cuerpo).toMatch(NEGACION);
  expect(renderizar('SOLICITUD_ENVIADA', 'en', VARIABLES).cuerpo).toMatch(NEGACION);
});

test('los correos existen en los dos idiomas y solo hablan del vencimiento del enlace', () => {
  for (const plantilla of Object.keys(correo.PLANTILLAS)) {
    for (const idioma of ['es', 'en']) {
      const { asunto, texto } = correo.renderizarCorreo(plantilla, idioma, VARIABLES);
      const todo = `${asunto} ${texto}`;
      expect([plantilla, idioma, ACEPTACION.test(todo), DIAGNOSTICO.test(todo)]).toEqual([
        plantilla,
        idioma,
        false,
        false,
      ]);
      expect(PLAZOS.test(todo.replace(/\d+ (horas|hours|minutos|minutes)/g, ''))).toBe(false);
    }
  }
});
