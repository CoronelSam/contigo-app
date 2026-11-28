'use strict';

// Nombres de los trabajos en cola. Lista cerrada: agregar uno exige actualizar src/jobs.js.

const TRABAJOS = Object.freeze({
  OCR_PROCESAR: 'ocr.procesar',
  PAQUETE_GENERAR: 'paquete.generar',
  NOTIFICACION_PUSH: 'notificacion.push',
  CORREO_ENVIAR: 'correo.enviar',
  IDEMPOTENCIA_PURGAR: 'idempotencia.purgar',
});

const NOMBRES = Object.freeze(Object.values(TRABAJOS));

/** Trabajos periódicos (cron en America/Tegucigalpa); los programa el worker al arrancar. */
const PROGRAMADOS = Object.freeze({
  [TRABAJOS.IDEMPOTENCIA_PURGAR]: '15 3 * * *',
});

/** Lanza si el nombre no es un trabajo conocido (error de programación). */
function validarNombre(nombre) {
  if (!NOMBRES.includes(nombre)) {
    throw new Error(
      `Trabajo desconocido: "${nombre}". Usa las constantes de core/cola/trabajos.js`,
    );
  }
}

module.exports = { ...TRABAJOS, TRABAJOS, NOMBRES, PROGRAMADOS, validarNombre };
