'use strict';

// GET /solicitudes/:id/derivaciones-locales: el coordinador ve las citas del caso para
// registrar el resultado (B3). Todos los datos son ficticios.

const crypto = require('node:crypto');
const f = require('../../../../test/factories');
const { limpiarBase } = require('../../../../test/helpers/db');
const { api } = require('../../../../test/helpers/app');
const { tokenPara } = require('../../../../test/helpers/auth');
const { listarDerivaciones } = require('../derivaciones.service');
const { con, caso, coordinador, derivar, enDias } = require('./ayudantes');

let coord;
let proveedor;

beforeEach(async () => {
  await limpiarBase();
  coord = await coordinador();
  proveedor = await f.crearProveedorLocal({
    nombre: 'Clínica Ficticia del Valle',
    especialidades: ['ortopedia_pediatrica'],
    contacto: { telefono: '+504 0000-0000', direccion: 'Calle ficticia 1' },
    notas: 'Nota ficticia del proveedor',
  });
});

const listar = (id, token = coord.token) =>
  con(api().get(`/api/v1/solicitudes/${id}/derivaciones-locales`), token);
const cambiar = (id, cuerpo) =>
  con(api().patch(`/api/v1/derivaciones-locales/${id}`), coord.token).send(cuerpo);

describe('GET /solicitudes/:id/derivaciones-locales', () => {
  test('todas las citas del caso, la más reciente primero, con el proveedor y si se pueden cambiar', async () => {
    const { solicitud } = await caso({ rutaDecidida: 'HONDURAS' });
    const primera = (
      await derivar(solicitud, coord.token, {
        proveedorId: proveedor.id,
        horaCita: '08:30',
        observaciones: 'Primera cita ficticia',
      }).expect(201)
    ).body.derivacion;
    const segunda = (
      await derivar(solicitud, coord.token, {
        proveedorId: proveedor.id,
        fechaCita: enDias(14),
      }).expect(201)
    ).body.derivacion;
    // Otro caso con su propia cita: no aparece.
    const otro = await caso({ rutaDecidida: 'HONDURAS' });
    await derivar(otro.solicitud, coord.token, { proveedorId: proveedor.id }).expect(201);

    const res = await listar(solicitud.id).expect(200);
    expect(res.body.map((d) => d.id)).toEqual([segunda.id, primera.id]);
    const [actual, anterior] = res.body;
    expect(actual).toEqual({
      id: segunda.id,
      solicitudId: solicitud.id,
      proveedor: {
        id: proveedor.id,
        nombre: 'Clínica Ficticia del Valle',
        tipo: 'clinica',
        departamento: { codigo: '08', nombre: 'Francisco Morazán' },
        municipio: { codigo: '0801', nombre: expect.any(String) },
        especialidades: ['ortopedia_pediatrica'],
        contacto: { telefono: '+504 0000-0000', direccion: 'Calle ficticia 1' },
        activo: true,
        notas: 'Nota ficticia del proveedor',
      },
      especialidad: 'ortopedia_pediatrica',
      fechaCita: enDias(14),
      horaCita: null,
      estado: 'programada',
      observaciones: null,
      reemplazaA: primera.id,
      actualizable: true,
      creadaEn: segunda.creadaEn,
      actualizadaEn: expect.stringMatching(/^\d{4}-\d{2}-\d{2}T.*Z$/),
    });
    // La reprogramada quedó cancelada y ya no se puede cambiar.
    expect(anterior).toMatchObject({
      id: primera.id,
      estado: 'cancelada',
      horaCita: '08:30',
      observaciones: 'Primera cita ficticia',
      reemplazaA: null,
      actualizable: false,
    });
    expect(Date.parse(anterior.actualizadaEn)).toBeGreaterThanOrEqual(
      Date.parse(anterior.creadaEn),
    );

    // Con el id de la lista se registra la atención; después ninguna cita es actualizable.
    await cambiar(actual.id, { estado: 'atendida' }).expect(200);
    const despues = (await listar(solicitud.id).expect(200)).body;
    expect(despues.map((d) => [d.estado, d.actualizable])).toEqual([
      ['atendida', false],
      ['cancelada', false],
    ]);
  });

  test('no asistió: la cita deja de ser actualizable hasta que se reprograma', async () => {
    const { solicitud } = await caso({ rutaDecidida: 'HONDURAS' });
    const cita = (await derivar(solicitud, coord.token, { proveedorId: proveedor.id }).expect(201))
      .body.derivacion;
    await cambiar(cita.id, { estado: 'no_asistio' }).expect(200);
    expect((await listar(solicitud.id).expect(200)).body).toEqual([
      expect.objectContaining({ id: cita.id, estado: 'no_asistio', actualizable: false }),
    ]);
  });

  test('caso sin derivaciones → lista vacía', async () => {
    const { solicitud } = await caso();
    expect((await listar(solicitud.id).expect(200)).body).toEqual([]);
  });

  test('id mal formado → 400; caso que no existe → 404', async () => {
    const malo = await listar('no-es-un-uuid').expect(400);
    expect(malo.body).toMatchObject({
      codigo: 'VALIDACION',
      campos: { 'params.id': 'FORMATO_INVALIDO' },
    });
    const inexistente = await listar(crypto.randomUUID()).expect(404);
    expect(inexistente.body.codigo).toBe('NO_ENCONTRADO');
  });

  test('sin token → 401; familia, voluntario y administrador → 403 aunque tengan relación', async () => {
    const { solicitud, tokenFamilia } = await caso({ rutaDecidida: 'HONDURAS' });
    await f.crearDerivacion({ solicitud, proveedor });
    const voluntario = await f.crearUsuario({ rol: 'voluntario' });
    await f.crearAsignacion({ solicitud, voluntario });

    const sinToken = await api()
      .get(`/api/v1/solicitudes/${solicitud.id}/derivaciones-locales`)
      .expect(401);
    expect(sinToken.body.codigo).toBe('NO_AUTENTICADO');
    const tokens = [
      tokenFamilia,
      await tokenPara(voluntario),
      await tokenPara(await f.crearUsuario({ rol: 'administrador' })),
    ];
    for (const token of tokens) {
      expect((await listar(solicitud.id, token).expect(403)).body.codigo).toBe('SIN_PERMISO');
    }
  });

  test('sin relación con el caso → 404 (core/acceso), sin revelar que existe', async () => {
    const { solicitud } = await caso({ rutaDecidida: 'HONDURAS' });
    await f.crearDerivacion({ solicitud, proveedor });
    // Solo el coordinador tiene el permiso de la ruta; el servicio igual exige la relación.
    const familiaAjena = await f.crearFamilia();
    const voluntarioNoAsignado = await f.crearUsuario({ rol: 'voluntario' });
    for (const usuario of [
      { id: familiaAjena.usuario.id, rol: 'familia' },
      { id: voluntarioNoAsignado.id, rol: 'voluntario' },
      { id: crypto.randomUUID(), rol: 'administrador' },
    ]) {
      await expect(listarDerivaciones(usuario, solicitud.id)).rejects.toMatchObject({
        status: 404,
        codigo: 'NO_ENCONTRADO',
      });
    }
  });
});
