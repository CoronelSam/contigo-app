'use strict';

// Trabajo "idempotencia.purgar" (diario, ver PROGRAMADOS en core/cola/trabajos.js): borra las
// claves de idempotencia vencidas. Sus respuestas guardadas pueden llevar datos del caso (por
// ejemplo el texto de un mensaje del chat) y no deben quedarse más que su vigencia de 24 h.

/**
 * @param {object} _datos
 * @param {{ logger: import('pino').Logger }} contexto
 * @returns {Promise<number>} Cuántas claves se borraron.
 */
module.exports = async function purgarIdempotencia(_datos, { logger }) {
  const { ClaveIdempotencia } = require('../../models');
  const { Op } = require('sequelize');
  const borradas = await ClaveIdempotencia.destroy({
    where: { expiraEn: { [Op.lt]: new Date() } },
  });
  logger.info({ borradas }, 'Claves de idempotencia vencidas borradas');
  return borradas;
};
