'use strict';

// Contratos del módulo coordinador (dueño de `solicitudes.coordinador_id`). Los usa el agente 13
// (administración) al desactivar a un coordinador o cambiarle el rol.

const { Op } = require('sequelize');
const { registrarBitacora } = require('../../core/auditoria');
const { ESTADOS_FINALES } = require('../../core/estados/constantes');

/**
 * Deja sin coordinador los casos abiertos de `coordinadorId`: vuelven a todos los coordinadores
 * (los avisos les llegan a todos) y el primero que confirme un expediente queda a cargo. Los casos
 * terminados conservan a su coordinador. Cada caso liberado queda en la bitácora.
 *
 * @param {{ coordinadorId: string, motivo?: string | null,
 *   transaction: import('sequelize').Transaction }} p
 * @returns {Promise<number>} Cuántos casos se liberaron.
 */
async function liberarCasos({ coordinadorId, motivo, transaction }) {
  const { Solicitud } = require('../../models');
  const casos = await Solicitud.findAll({
    where: { coordinadorId, estado: { [Op.notIn]: ESTADOS_FINALES } },
    lock: transaction.LOCK.UPDATE,
    transaction,
  });
  for (const caso of casos) {
    await caso.update({ coordinadorId: null }, { transaction });
    await registrarBitacora({
      accion: 'solicitud.liberar_coordinador',
      entidad: 'solicitudes',
      entidadId: caso.id,
      solicitudId: caso.id,
      antes: { coordinadorId },
      despues: { coordinadorId: null, motivo: motivo ?? null },
      transaction,
    });
  }
  return casos.length;
}

module.exports = { liberarCasos };
