'use strict';

// Consentimientos (20). La familia abre el texto completo antes de decidir y el backend lo
// registra. Se guardan la decisión, el texto (versión e idioma), quién, cuándo, IP y dispositivo.
// La app nunca firma: si el tipo requiere firma, queda pendiente hasta que la hoja firmada se
// valida como documento.
//
// La hoja firmada se vincula sola por tipo de documento (`TIPO_DOCUMENTO_FIRMADO`): al decidir
// sin `documentoFirmadoId`, y cada vez que la hoja vigente de la solicitud se captura o cambia de
// estado (la suba la familia o el voluntario en jornada). Así un caso nunca queda con la firma
// pendiente por una hoja que nadie vinculó.

const { Op } = require('sequelize');
const { obtenerSolicitudConAcceso, exigirEdicion } = require('../../core/acceso');
const { registrarBitacora, auditarCambio } = require('../../core/auditoria');
const {
  TIPOS_CONSENTIMIENTO,
  TIPO_DOCUMENTO_FIRMADO,
  estadoExpediente,
} = require('../../core/expediente');
const { ESTADOS_DOCUMENTO: D } = require('../../core/estados/constantes');
const contexto = require('../../core/contexto');
const { validacion } = require('../../core/errores');
const { logger } = require('../../core/logger');
const errores = require('./solicitudes.errores');
const { documentoDeLaSolicitud } = require('./profesional.service');
const { iso, leerConfiguracion, filaBloqueada } = require('./solicitudes.util');

const modelos = () => require('../../models');

async function tiposConFirma(transaction) {
  const valor = await leerConfiguracion(
    'consentimientos.requieren_firma',
    TIPOS_CONSENTIMIENTO,
    transaction,
  );
  return new Set(Array.isArray(valor) ? valor : TIPOS_CONSENTIMIENTO);
}

/**
 * Estado de la firma tras una decisión. Solo se firma lo que se acepta y está en
 * `consentimientos.requieren_firma`; queda `firmado` cuando la hoja firmada está VALIDADO.
 */
function estadoFirmaDe({ tipo, decision, documento }, conFirma) {
  if (decision !== 'acepta' || !conFirma.has(tipo)) return 'no_aplica';
  return documento?.estado === D.VALIDADO ? 'firmado' : 'pendiente';
}

/** Tipo de consentimiento de cada tipo de documento de hoja firmada (el inverso del mapa). */
const CONSENTIMIENTO_DE_HOJA = Object.freeze(
  Object.fromEntries(Object.entries(TIPO_DOCUMENTO_FIRMADO).map(([c, d]) => [d, c])),
);

const conTipo = { association: 'tipoDocumento', attributes: ['codigo'] };

/**
 * ¿El documento es la hoja vigente de ese consentimiento en esa solicitud? (Hay a lo sumo una por
 * tipo: el índice `documentos_vigente_unico` solo admite un vigente por solicitud y tipo.)
 * @param {object | null} documento Documento con `tipoDocumento` incluido.
 */
function esHojaVigente(documento, solicitudId, tipo) {
  return Boolean(
    documento?.vigente &&
    documento.solicitudId === solicitudId &&
    documento.tipoDocumento?.codigo === TIPO_DOCUMENTO_FIRMADO[tipo],
  );
}

/**
 * Hoja firmada vigente de ese consentimiento en la solicitud, si ya se capturó (no en FALTA).
 * Solo busca en la misma solicitud: nunca se vincula el documento de otro caso.
 */
async function hojaVigente(solicitudId, tipo, transaction) {
  const { Documento } = modelos();
  return Documento.findOne({
    where: { solicitudId, vigente: true, estado: { [Op.ne]: D.FALTA } },
    include: [{ ...conTipo, where: { codigo: TIPO_DOCUMENTO_FIRMADO[tipo] } }],
    transaction,
  });
}

/**
 * Vínculo automático de la hoja firmada a un consentimiento aceptado, con su firma recalculada.
 * Queda en la bitácora como `consentimientos.vincular_hoja_firmada`.
 */
async function vincularHoja(fila, hoja, conFirma, transaction) {
  await auditarCambio(
    fila,
    {
      documentoFirmadoId: hoja.id,
      estadoFirma: estadoFirmaDe(
        { tipo: fila.tipo, decision: fila.decision, documento: hoja },
        conFirma,
      ),
    },
    { transaction, accion: 'consentimientos.vincular_hoja_firmada' },
  );
}

/**
 * Vincula el documento a su consentimiento si es la hoja firmada vigente de un consentimiento
 * aceptado de la misma solicitud. No toca un consentimiento no aceptado ni el que ya apunta a otra
 * hoja vigente de su tipo; sí mueve el vínculo que apunta a una hoja que dejó de ser vigente.
 */
async function vincularPorTipo(documento, conFirma, transaction) {
  const { TipoDocumento, Consentimiento, Documento } = modelos();
  if (!documento.vigente || documento.estado === D.FALTA) return;
  const tipoDocumento = await TipoDocumento.findByPk(documento.tipoDocumentoId, {
    attributes: ['codigo'],
    transaction,
  });
  const tipo = CONSENTIMIENTO_DE_HOJA[tipoDocumento?.codigo];
  if (!tipo) return;

  const fila = await Consentimiento.findOne({
    where: { solicitudId: documento.solicitudId, tipo },
    lock: transaction.LOCK.UPDATE,
    transaction,
  });
  if (fila?.decision !== 'acepta' || fila.documentoFirmadoId === documento.id) return;
  if (fila.documentoFirmadoId) {
    const actual = await Documento.findByPk(fila.documentoFirmadoId, {
      include: [conTipo],
      transaction,
    });
    if (esHojaVigente(actual, fila.solicitudId, tipo)) return;
  }
  await vincularHoja(fila, documento, conFirma, transaction);
}

/** Última versión de cada tipo en ese idioma, ya vigente. */
async function ultimasVersiones({ idioma, tipo, transaction } = {}) {
  const { TextoConsentimiento } = modelos();
  const textos = await TextoConsentimiento.findAll({
    where: {
      ...(idioma ? { idioma } : {}),
      ...(tipo ? { tipo } : {}),
      vigenteDesde: { [Op.lte]: new Date() },
    },
    order: [['version', 'DESC']],
    transaction,
  });
  const porClave = new Map();
  for (const t of textos) {
    const clave = `${t.tipo}:${t.idioma}`;
    if (!porClave.has(clave)) porClave.set(clave, t);
  }
  return [...porClave.values()];
}

/** El texto es la última versión vigente de su tipo en su idioma. */
async function exigirVigente(texto, transaction) {
  const [ultima] = await ultimasVersiones({ idioma: texto.idioma, tipo: texto.tipo, transaction });
  if (!ultima || ultima.id !== texto.id) throw errores.textoNoVigente();
}

/**
 * GET /consentimientos/textos: el texto vigente de cada tipo en el idioma pedido.
 * @param {'es' | 'en'} idioma
 */
async function textosVigentes(idioma) {
  const [textos, conFirma] = await Promise.all([ultimasVersiones({ idioma }), tiposConFirma()]);
  const orden = (t) => TIPOS_CONSENTIMIENTO.indexOf(t.tipo);
  return textos
    .sort((a, b) => orden(a) - orden(b))
    .map((t) => ({
      id: t.id,
      tipo: t.tipo,
      version: t.version,
      idioma: t.idioma,
      titulo: t.titulo,
      cuerpo: t.cuerpo,
      vigenteDesde: iso(t.vigenteDesde),
      obligatorio: true,
      requiereFirma: conFirma.has(t.tipo),
    }));
}

/**
 * POST /consentimientos/textos/:id/abierto: la familia abrió el texto completo.
 *
 * Si ya había una decisión sobre OTRO texto (otra versión u otro idioma), se anula: una decisión
 * siempre corresponde al texto guardado en la misma fila, y el nuevo texto exige decidir de nuevo.
 *
 * @param {{ id: string, rol: string }} usuario
 * @param {string} textoId
 * @param {{ solicitudId: string }} cuerpo
 */
async function registrarApertura(usuario, textoId, { solicitudId }) {
  const { sequelize, TextoConsentimiento, Consentimiento } = modelos();
  return sequelize.transaction(async (transaction) => {
    const texto = await TextoConsentimiento.findByPk(textoId, { transaction });
    if (!texto) throw errores.textoNoEncontrado();
    const solicitud = await obtenerSolicitudConAcceso(usuario, solicitudId, { transaction });
    await exigirEdicion(usuario, solicitud, { seccion: 'consentimientos', transaction });
    await exigirVigente(texto, transaction);

    const fila = await filaBloqueada(
      Consentimiento,
      { solicitudId: solicitud.id, tipo: texto.tipo },
      transaction,
    );
    const anulaDecision = Boolean(fila.decision) && fila.textoId !== texto.id;
    const antes = { textoId: fila.textoId, decision: fila.decision };
    await fila.update(
      {
        textoId: texto.id,
        textoAbiertoEn: new Date(),
        ...(anulaDecision
          ? {
              decision: null,
              decididoPor: null,
              decididoEn: null,
              estadoFirma: 'pendiente',
              documentoFirmadoId: null,
            }
          : {}),
      },
      { transaction },
    );
    await registrarBitacora({
      accion: 'consentimientos.abrir_texto',
      entidad: 'consentimientos',
      entidadId: fila.id,
      solicitudId: solicitud.id,
      antes,
      despues: {
        textoId: fila.textoId,
        decision: fila.decision,
        textoVersion: texto.version,
        textoIdioma: texto.idioma,
      },
      transaction,
    });
    return {
      tipo: fila.tipo,
      textoId: fila.textoId,
      textoAbiertoEn: iso(fila.textoAbiertoEn),
      decision: fila.decision ?? null,
    };
  });
}

/**
 * PUT /solicitudes/:id/consentimientos/:tipo: decisión de la familia.
 *
 * `documentoFirmadoId` vincula esa hoja (vigente, de esta solicitud y del tipo que corresponde).
 * Si no viene (o viene `null`) y no hay una hoja vigente vinculada, al aceptar se vincula la hoja
 * firmada vigente de ese tipo, si ya se subió.
 * @param {{ id: string, rol: string }} usuario
 * @param {string} solicitudId
 * @param {string} tipo
 * @param {{ decision: 'acepta' | 'no_acepta', textoId: string, documentoFirmadoId?: string | null }} cuerpo
 */
async function decidir(usuario, solicitudId, tipo, { decision, textoId, documentoFirmadoId }) {
  const { sequelize, TextoConsentimiento, Consentimiento, Documento } = modelos();
  return sequelize.transaction(async (transaction) => {
    const solicitud = await obtenerSolicitudConAcceso(usuario, solicitudId, { transaction });
    await exigirEdicion(usuario, solicitud, { seccion: 'consentimientos', transaction });

    const texto = await TextoConsentimiento.findByPk(textoId, { transaction });
    if (!texto || texto.tipo !== tipo) throw validacion({ textoId: 'NO_CORRESPONDE' });
    await exigirVigente(texto, transaction);

    const fila = await Consentimiento.findOne({
      where: { solicitudId: solicitud.id, tipo },
      lock: transaction.LOCK.UPDATE,
      transaction,
    });
    if (!fila || fila.textoId !== texto.id || !fila.textoAbiertoEn) throw errores.textoNoAbierto();

    let documento = null;
    if (documentoFirmadoId) {
      documento = await documentoDeLaSolicitud(
        documentoFirmadoId,
        solicitud.id,
        TIPO_DOCUMENTO_FIRMADO[tipo],
        'documentoFirmadoId',
        transaction,
      );
    } else if (documentoFirmadoId === undefined && fila.documentoFirmadoId) {
      documento = await Documento.findByPk(fila.documentoFirmadoId, {
        include: [conTipo],
        transaction,
      });
    }
    // Sin hoja indicada y sin una hoja vigente ya vinculada, se toma la hoja firmada vigente de
    // ese tipo si la familia o el voluntario ya la subieron (orden "sube la hoja y luego decide").
    // Solo para lo aceptado: lo que no se acepta no necesita firma.
    const hoja =
      !documentoFirmadoId && decision === 'acepta' && !esHojaVigente(documento, solicitud.id, tipo)
        ? await hojaVigente(solicitud.id, tipo, transaction)
        : null;

    const conFirma = await tiposConFirma(transaction);
    const ctx = contexto.actual();
    await auditarCambio(
      fila,
      {
        decision,
        decididoPor: usuario.id,
        decididoEn: new Date(),
        ip: ctx.ip,
        dispositivo: ctx.dispositivo,
        documentoFirmadoId: documento?.id ?? null,
        estadoFirma: estadoFirmaDe({ tipo, decision, documento }, conFirma),
      },
      { transaction, accion: 'consentimientos.decidir', solicitudId: solicitud.id },
    );
    if (hoja) await vincularHoja(fila, hoja, conFirma, transaction);
    // La firma que se muestra sale del expediente, que sabe si el paquete fijado pide la hoja.
    const { consentimientos } = await estadoExpediente(solicitud.id, { transaction });
    const vista = consentimientos.find((c) => c.tipo === tipo);
    return {
      ...formatearConsentimiento(fila, texto, conFirma),
      estadoFirma: vista.estadoFirma,
      firmaPendiente: vista.firmaPendiente,
    };
  });
}

function formatearConsentimiento(fila, texto, conFirma) {
  return {
    tipo: fila.tipo,
    decision: fila.decision ?? null,
    textoId: fila.textoId ?? null,
    textoVersion: texto?.version ?? null,
    textoIdioma: texto?.idioma ?? null,
    textoAbiertoEn: iso(fila.textoAbiertoEn),
    decididoEn: iso(fila.decididoEn),
    estadoFirma: fila.decision ? fila.estadoFirma : null,
    firmaPendiente:
      Boolean(fila.decision) && conFirma.has(fila.tipo) && fila.estadoFirma === 'pendiente',
    documentoFirmadoId: fila.documentoFirmadoId ?? null,
  };
}

/**
 * Recalcula las firmas y los vínculos cuando un documento cambia (`documento.capturado` o
 * `documento.estado_cambiado`, emitidos por el agente 06 con `{ documentoId }`):
 *
 * - Si el documento es una versión nueva (`reemplaza_a`), las hojas firmadas y la certificación
 *   que apuntaban a la versión anterior pasan a apuntar a la nueva.
 * - Si es la hoja firmada vigente de un consentimiento aceptado de su solicitud que no tiene hoja
 *   vigente vinculada, se vincula a él (`consentimientos.vincular_hoja_firmada`), venga de la
 *   familia o del voluntario en jornada.
 * - La firma de cada consentimiento que apunta al documento queda `firmado` si el documento está
 *   VALIDADO y `pendiente` si no.
 *
 * Es recalculable: correrlo 2 veces deja lo mismo.
 * @param {{ documentoId?: string }} datos
 */
async function recalcularPorDocumento(datos) {
  const documentoId = datos?.documentoId;
  if (!documentoId) return;
  const { sequelize, Documento, Consentimiento, ProfesionalSalud } = modelos();
  await sequelize.transaction(async (transaction) => {
    const documento = await Documento.findByPk(documentoId, { transaction });
    if (!documento) return;

    if (documento.reemplazaA && documento.vigente) {
      const anteriores = await Consentimiento.findAll({
        where: { documentoFirmadoId: documento.reemplazaA },
        transaction,
      });
      for (const c of anteriores) {
        await auditarCambio(
          c,
          { documentoFirmadoId: documento.id },
          { transaction, accion: 'consentimientos.nueva_version_firmada' },
        );
      }
      const profesionales = await ProfesionalSalud.findAll({
        where: { documentoCertificacionId: documento.reemplazaA },
        transaction,
      });
      for (const p of profesionales) {
        await auditarCambio(
          p,
          { documentoCertificacionId: documento.id },
          { transaction, accion: 'profesionales_salud.nueva_version_certificacion' },
        );
      }
    }

    const conFirma = await tiposConFirma(transaction);
    await vincularPorTipo(documento, conFirma, transaction);
    const consentimientos = await Consentimiento.findAll({
      where: { documentoFirmadoId: documento.id },
      transaction,
    });
    for (const c of consentimientos) {
      const estadoFirma = estadoFirmaDe(
        { tipo: c.tipo, decision: c.decision, documento },
        conFirma,
      );
      if (c.decision && c.estadoFirma !== estadoFirma) {
        await auditarCambio(c, { estadoFirma }, { transaction, accion: 'consentimientos.firma' });
      }
    }
  });
}

/** Igual que recalcularPorDocumento, pero nunca lanza (handler de eventos). */
async function alCambiarDocumento(datos) {
  try {
    await recalcularPorDocumento(datos);
  } catch (err) {
    logger.error({ err, documentoId: datos?.documentoId }, 'No se pudo recalcular la firma');
  }
}

module.exports = {
  TIPO_DOCUMENTO_FIRMADO,
  textosVigentes,
  registrarApertura,
  decidir,
  recalcularPorDocumento,
  alCambiarDocumento,
  tiposConFirma,
  formatearConsentimiento,
};
