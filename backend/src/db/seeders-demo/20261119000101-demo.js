'use strict';

const { sembrarDemo, quitarDemo } = require('../semillas/demo');
const { borrarObjetosDemo } = require('../semillas/demo-archivos');

/**
 * Datos de demostración ficticios: pnpm db:seed:demo (nunca en producción).
 * Usuarios *.demo@vanguardia.test con la contraseña de SEED_DEMO_CONTRASENA, 6 casos con su
 * expediente y 2 plantillas ficticias (INTERNACIONAL y MEXICO).
 *
 * Para quitarlos (también los archivos guardados en disco):
 *   pnpm exec sequelize-cli db:seed:undo --seeders-path src/db/seeders-demo --seed 20261119000101-demo.js
 */
module.exports = {
  async up(queryInterface) {
    const claves = [];
    try {
      await queryInterface.sequelize.transaction((transaction) =>
        sembrarDemo({
          queryInterface,
          transaction,
          contrasena: process.env.SEED_DEMO_CONTRASENA,
          claves,
        }),
      );
    } catch (err) {
      // Lo que se subió antes del error no tiene fila que lo referencie.
      await borrarObjetosDemo({ claves });
      throw err;
    }
  },

  async down(queryInterface) {
    const objetos = await queryInterface.sequelize.transaction((transaction) =>
      quitarDemo({ queryInterface, transaction }),
    );
    // Los archivos se borran después del commit: si la limpieza falla, siguen en su lugar.
    await borrarObjetosDemo(objetos);
  },
};
