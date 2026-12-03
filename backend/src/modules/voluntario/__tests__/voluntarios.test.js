'use strict';

// GET /voluntarios: el coordinador elige a quién asignar un caso (B2). Todos los datos son
// ficticios.

const f = require('../../../../test/factories');
const { limpiarBase } = require('../../../../test/helpers/db');
const { api } = require('../../../../test/helpers/app');
const { tokenPara } = require('../../../../test/helpers/auth');
const { con } = require('./ayudantes');

let tc;
let angela;
let beatriz;
let carlos;

beforeEach(async () => {
  await limpiarBase();
  tc = await tokenPara(await f.crearUsuario({ rol: 'coordinador', nombres: 'Ana' }));
  // Se crean en desorden: la respuesta va por nombre, sin distinguir acentos ni mayúsculas.
  carlos = await f.crearUsuario({ rol: 'voluntario', nombres: 'Carlos', apellidos: 'Prueba Uno' });
  angela = await f.crearUsuario({ rol: 'voluntario', nombres: 'Ángela', apellidos: 'Ficticia' });
  beatriz = await f.crearUsuario({ rol: 'voluntario', nombres: 'beatriz', apellidos: 'Ejemplo' });
});

const listar = (query = '', token = tc) => con(api().get(`/api/v1/voluntarios${query}`), token);
const nombres = async (query) =>
  (await listar(query).expect(200)).body.datos.map((v) => `${v.nombres} ${v.apellidos}`);

describe('GET /voluntarios', () => {
  test('solo voluntarios activos, por nombre, con lo mínimo y sus casos activos', async () => {
    // Carlos: 2 asignaciones activas y 1 cerrada. Beatriz: 1 activa. Ángela: ninguna.
    const compartida = await f.crearSolicitud({ estado: 'CAPTURA', modalidad: 'fotos' });
    await f.crearAsignacion({ solicitud: compartida, voluntario: carlos });
    await f.crearAsignacion({ solicitud: compartida, voluntario: beatriz });
    await f.crearAsignacion({ voluntario: carlos });
    await f.crearAsignacion({ voluntario: carlos, activa: false });
    // No aparecen: voluntarios inactivos o invitados, ni usuarios de otro rol con nombres parecidos.
    await f.crearUsuario({ rol: 'voluntario', nombres: 'Ángel', estado: 'inactivo' });
    await f.crearUsuario({ rol: 'voluntario', nombres: 'Bruno', estado: 'invitado' });
    await f.crearUsuario({ rol: 'familia', nombres: 'Alba' });
    await f.crearUsuario({ rol: 'administrador', nombres: 'Abel' });

    const res = await listar().expect(200);
    expect(res.body).toEqual({
      datos: [
        { id: angela.id, nombres: 'Ángela', apellidos: 'Ficticia', casosActivos: 0 },
        { id: beatriz.id, nombres: 'beatriz', apellidos: 'Ejemplo', casosActivos: 1 },
        { id: carlos.id, nombres: 'Carlos', apellidos: 'Prueba Uno', casosActivos: 2 },
      ],
      paginacion: { page: 1, limit: 20, total: 3 },
    });
  });

  test('cerrar una asignación baja el contador del voluntario', async () => {
    const asignacion = await f.crearAsignacion({ voluntario: beatriz });
    const contador = async () =>
      (await listar().expect(200)).body.datos.find((v) => v.id === beatriz.id).casosActivos;
    expect(await contador()).toBe(1);
    await con(api().patch(`/api/v1/asignaciones/${asignacion.id}`), tc)
      .send({ activa: false })
      .expect(200);
    expect(await contador()).toBe(0);
  });

  test('q busca en nombres y apellidos sin acentos ni mayúsculas; los comodines no', async () => {
    expect(await nombres('?q=angela')).toEqual(['Ángela Ficticia']);
    expect(await nombres('?q=EJEMPLO')).toEqual(['beatriz Ejemplo']);
    expect(await nombres(`?q=${encodeURIComponent('carlos prueba')}`)).toEqual([
      'Carlos Prueba Uno',
    ]);
    expect(await nombres('?q=a')).toEqual([
      'Ángela Ficticia',
      'beatriz Ejemplo',
      'Carlos Prueba Uno',
    ]);
    expect(await nombres('?q=nadie')).toEqual([]);
    expect(await nombres(`?q=${encodeURIComponent('%')}`)).toEqual([]);
    expect(await nombres('?q=_')).toEqual([]);
  });

  test('paginación estándar con orden estable', async () => {
    const primera = (await listar('?limit=2').expect(200)).body;
    expect(primera.datos.map((v) => v.id)).toEqual([angela.id, beatriz.id]);
    expect(primera.paginacion).toEqual({ page: 1, limit: 2, total: 3 });
    const segunda = (await listar('?page=2&limit=2').expect(200)).body;
    expect(segunda.datos.map((v) => v.id)).toEqual([carlos.id]);
    expect(segunda.paginacion).toEqual({ page: 2, limit: 2, total: 3 });
    const fuera = (await listar('?page=5&limit=2').expect(200)).body;
    expect(fuera).toEqual({ datos: [], paginacion: { page: 5, limit: 2, total: 3 } });
  });

  test('query mal formada → 400', async () => {
    const casos = [
      ['?limit=0', { 'query.limit': 'MUY_PEQUENO' }],
      ['?limit=101', { 'query.limit': 'MUY_GRANDE' }],
      ['?page=0', { 'query.page': 'MUY_PEQUENO' }],
      ['?page=uno', { 'query.page': 'TIPO_INVALIDO' }],
      ['?q=', { 'query.q': 'MUY_CORTO' }],
      [`?q=${'x'.repeat(101)}`, { 'query.q': 'MUY_LARGO' }],
    ];
    for (const [query, campos] of casos) {
      const res = await listar(query).expect(400);
      expect(res.body).toMatchObject({ codigo: 'VALIDACION', campos });
    }
  });

  test('sin token → 401; familia, voluntario y administrador → 403', async () => {
    const sinToken = await api().get('/api/v1/voluntarios').expect(401);
    expect(sinToken.body.codigo).toBe('NO_AUTENTICADO');
    for (const rol of ['familia', 'voluntario', 'administrador']) {
      const res = await listar('', await tokenPara(await f.crearUsuario({ rol }))).expect(403);
      expect(res.body.codigo).toBe('SIN_PERMISO');
    }
  });
});
