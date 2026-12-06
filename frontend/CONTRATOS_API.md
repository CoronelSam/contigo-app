# Rutas API verificadas en el ZIP recibido

Fuente: rutas y esquemas existentes del backend del compañero. Base URL `/api/v1`.

## Transporte y configuración

`API_BASE_URL` debe usar HTTPS para servidores remotos fuera del modo de
desarrollo. En modo debug se permite HTTP para probar con un backend de LAN;
HTTP local también se permite para `localhost`, `127.0.0.1`, `::1` y el
emulador Android `10.0.2.2`. Los builds de producción deben usar HTTPS. La URL
base no debe incluir credenciales, query strings ni fragmentos.

| UI | Método/ruta | Campos enviados o respuesta relevante |
| -- | -- | -- |
| 03 | POST `/auth/login` | `correo`, `contrasena`, `dispositivo` opcional → `accessToken`, `refreshToken`, `usuario.rol` |
| 04 | POST `/auth/register` | `nombres`, `apellidos`, `telefono`, `correo`, `contrasena`, `idioma`, `aceptaTerminos`, `terminosVersion` |
| 05 | POST `/auth/password/forgot` | `correo` |
| Sesión | POST `/auth/refresh` | `refreshToken` |
| 06 | GET `/me` | perfil del usuario |
| 06 | PATCH `/me/password` | `actual`, `nueva` |
| 06 | POST `/auth/logout` | `refreshToken` opcional; requiere access token |
| 07 | GET `/me/resumen` | `contadores`, `ninos` |
| 08 | GET `/pacientes` | `{datos: [...], paginacion: {...}}` |
| 09 | POST `/pacientes` | `nombres`, `apellidoPaterno`, `apellidoMaterno`, `fechaNacimiento`, `sexo`, `departamentoCodigo`, `municipioCodigo`, `direccion` |
| 09 | GET `/catalogos/departamentos` | Lista `codigo`, `nombre` |
| 09 | GET `/catalogos/departamentos/:id/municipios` | Lista `codigo`, `nombre` |
| 10 | GET `/catalogos/parentesco` | Lista `codigo`, `etiqueta` |
| 10 | POST `/pacientes/:id/tutores` | `nombres`, `apellidos`, `parentesco`, `telefono`, `correo`, `direccion`, `esLaCuentaActual`, `esResponsableLegal`, `confirmoResponsableLegal` |
| 11 | POST `/solicitudes` | `pacienteId` UUID |
| 12 | PUT `/solicitudes/:id/modalidad` | `modalidad`: `app` o `fotos` |
| 31 | GET `/solicitudes/:id/mensajes` | Query `limit` (1–100, por defecto 30) y `antesDe` (cursor: id del último mensaje recibido); no usa `page` → `{datos: [...], siguiente, noLeidos}`, del más reciente al más antiguo. `siguiente` es el `antesDe` de la próxima página o `null` |
| 31 | POST `/solicitudes/:id/mensajes` | JSON `{cuerpo}` (1–4000 caracteres) o multipart con `cuerpo` opcional y `archivo` (JPEG, PNG, WebP o PDF; máx. 10 MB por defecto, `ARCHIVOS_MAX_MB`). `Idempotency-Key` recomendado → 201 con el mensaje |
| 31 | POST `/solicitudes/:id/mensajes/leidos` | `{hastaId}` (id de un mensaje del caso, incluido) → `{marcados, noLeidos}` |
| 32 | GET `/notificaciones` | Query `estado` (`todas` por defecto, `no_leidas`, `leidas`), `page`, `limit` → `{datos: [...], paginacion: {...}, noLeidas}` |
| 32 | PATCH `/notificaciones/:id/leida` | Sin cuerpo → `{notificacion, noLeidas}` |
| 32 | POST `/notificaciones/leer-todas` | Sin cuerpo → `{marcadas, noLeidas: 0}` |
| 44 (F3) | GET `/voluntarios` | Coordinador. Query `q`, `page`, `limit` → `{datos: [{id, nombres, apellidos, casosActivos}], paginacion: {...}}` |
| 44 (F3) | GET `/solicitudes/:id/asignaciones` | Coordinador. Lista (sin paginar) de las asignaciones del caso: primero las activas, luego las cerradas, de la más reciente a la más antigua |
| 45 | POST `/solicitudes/:id/correcciones` | Coordinador. `{seccion, motivo, observaciones?}`; `seccion` es una de las 6 secciones del formulario o `profesional_salud` |
| 46 (F4) | GET `/solicitudes/:id/derivaciones-locales` | Coordinador. Lista (sin paginar) de las citas del caso, la más reciente primero, con `proveedor` completo y `actualizable` |

### Mensajes del caso (31)

- Participan la familia vinculada al niño y los coordinadores. El voluntario y el administrador reciben 403 `SIN_PERMISO`; una familia sin relación con el caso, 404 `NO_ENCONTRADO`.
- Cada mensaje: `id`, `autor`, `cuerpo` (texto o `null`), `archivo` (`{id, mime}` o `null`), `creadoEn`, `leidoEn` (o `null`) y `esMio`.
- `autor.tipo` es `familia` o `equipo`. Ante la familia, el personal llega solo con `autor.etiqueta` ("Coordinador del caso / Equipo Vanguardia"), sin `id` ni `nombre`. El coordinador sí ve `autor.id` y `autor.nombre`.
- `noLeidos` cuenta solo los mensajes de la otra parte que siguen sin leer. Al marcar como leídos con `hastaId`, los mensajes propios no cambian.
- El adjunto se abre con `GET /archivos/:id/url`, usando `archivo.id`. Los mensajes no se pueden editar ni borrar.
- Errores: sin texto ni archivo, 400 con `campos.cuerpo = REQUERIDO`; texto de más de 4000 caracteres, `MUY_LARGO`; un campo que no existe, `CAMPO_NO_PERMITIDO`. Tipo de archivo no permitido: 400 `ARCHIVO_TIPO_NO_PERMITIDO`. Archivo demasiado grande: 413 `ARCHIVO_DEMASIADO_GRANDE`. `antesDe` o `hastaId` de otro caso: 400 con `campos.<campo> = NO_PERTENECE_AL_CASO`. La misma `Idempotency-Key` con otro cuerpo: 422 `IDEMPOTENCIA_CUERPO_DISTINTO`; mientras la primera petición sigue en curso: 409 `IDEMPOTENCIA_EN_PROCESO`. Un reintento idéntico devuelve el mismo mensaje con la cabecera `Idempotency-Replayed: true`.

### Notificaciones (32)

- Todos los roles tienen su bandeja, y cada usuario solo ve y marca las suyas. Marcar la notificación de otro usuario responde 404.
- Cada notificación: `id`, `tipo`, `categoria` (`mensajes`, `correcciones`, `documentos`, `citas`, `estados` o `null`), `titulo`, `cuerpo`, `enlace` (ruta interna, por ejemplo `solicitudes/<id>/mensajes`, o `null`), `solicitudId` (o `null`), `leidaEn` (o `null`) y `creadaEn`.
- Los textos ya llegan en el idioma del usuario. `noLeidas` es el total de no leídas del usuario, sin importar el filtro aplicado. Si una notificación ya estaba leída, marcarla otra vez conserva su `leidaEn`.

### Coordinador: elegir voluntario (F3)

`GET /voluntarios` requiere el permiso `asignacion.gestionar`, que solo tiene el coordinador. Sin token responde 401; con otro rol, 403.

- Devuelve solo los voluntarios activos, ordenados por nombre y luego por apellidos (sin distinguir acentos ni mayúsculas). Usuarios invitados, inactivos o de otro rol no aparecen.
- `q` (1–100 caracteres) busca en nombres y apellidos sin distinguir acentos. Paginación estándar: `page` desde 1 y `limit` de 1 a 100 (por defecto 20). Si la query no es válida, responde 400 `VALIDACION`, por ejemplo con `campos["query.limit"]`.
- `casosActivos` es el número de asignaciones activas del voluntario y sirve para repartir la carga. No se devuelven correo, teléfono ni otros datos de la cuenta.
- Con el `id` elegido: `POST /solicitudes/:id/asignaciones` con `{voluntarioId, notas?}`, o `PATCH /asignaciones/:id` con `{activa: false, voluntarioId}` para reasignar.

```json
{
  "datos": [
    { "id": "2b1f…", "nombres": "Ángela", "apellidos": "Ficticia", "casosActivos": 0 },
    { "id": "9c4e…", "nombres": "Carlos", "apellidos": "Prueba Uno", "casosActivos": 2 }
  ],
  "paginacion": { "page": 1, "limit": 20, "total": 2 }
}
```

### Coordinador: asignaciones del caso (F3)

`GET /solicitudes/:id/asignaciones` requiere el mismo permiso `asignacion.gestionar` (solo coordinador). Sin token responde 401; con familia, voluntario o administrador, 403. Si el id está mal formado responde 400 (`campos["params.id"] = FORMATO_INVALIDO`), y si el caso no existe, 404 `NO_ENCONTRADO`.

- Devuelve todas las asignaciones del caso: primero las activas y después las cerradas, cada grupo de la más reciente a la más antigua. Si nunca se asignó a nadie, devuelve `[]`.
- Cada asignación: `id`, `solicitudId`, `voluntario` (`{id, nombres, apellidos}`, sin correo ni teléfono), `estado`, `activa`, `notas`, `creadaEn` y `actualizadaEn`, igual que la respuesta de `POST /solicitudes/:id/asignaciones`.
- El `id` de una asignación activa es el que usa `PATCH /asignaciones/:id` para reasignar (`{activa: false, voluntarioId}`) o cerrarla (`{activa: false}`).

### Coordinador: corregir el profesional de salud (45)

- En `GET /solicitudes/:id/validacion`, el bloque `{tipo: 'profesional', codigo: 'profesional_salud'}` trae la acción `solicitar_correccion_seccion`, igual que las secciones del formulario.
- `POST /solicitudes/:id/correcciones` con `{seccion: 'profesional_salud', motivo, observaciones?}` abre los datos del profesional para la familia; en `EN_REVISION` el caso pasa a `INFO_ADICIONAL`.
- Mientras esa corrección está abierta, la familia puede usar `PUT /solicitudes/:id/profesional-salud`; sin ella responde 409 `SOLICITUD_EDICION_BLOQUEADA`. En cuanto la familia lo guarda (aunque no cambie nada), la corrección se resuelve sola. Si lo guarda el personal, sigue abierta.
- La familia sabe qué corregir con `GET /solicitudes/:id/correcciones?estado=abierta`: la corrección trae `tipo: 'seccion'` y `seccion: 'profesional_salud'`.

### Coordinador: citas de la ruta Honduras (F4)

`GET /solicitudes/:id/derivaciones-locales` requiere el permiso `derivacion.gestionar` (solo coordinador). Sin token responde 401; con familia, voluntario o administrador, 403. Si el id está mal formado responde 400 (`campos["params.id"] = FORMATO_INVALIDO`), y si el caso no existe, 404 `NO_ENCONTRADO`.

- Devuelve todas las citas del caso, de la más reciente a la más antigua, incluidas las canceladas o reprogramadas. Si el caso no tiene citas, devuelve `[]`.
- Cada cita trae `id`, `solicitudId`, `proveedor` (`id`, `nombre`, `tipo`, `departamento`, `municipio`, `especialidades`, `contacto`, `activo` y `notas`, igual que en `GET /proveedores-locales`), `especialidad` (código), `fechaCita` (`YYYY-MM-DD`), `horaCita` (`HH:MM` o `null`), `estado` (`programada`, `atendida`, `no_asistio` o `cancelada`), `observaciones`, `reemplazaA` (id de la cita que reprogramó, o `null`), `actualizable`, `creadaEn` y `actualizadaEn`.
- `actualizable: true` indica la cita que acepta `PATCH /derivaciones-locales/:id`: está programada, no se reprogramó y el caso está en `DERIVADA_HN`. Con su `id` se registra el resultado: `{estado: atendida | no_asistio | cancelada, volverAEvaluacion?}`, o se cambia `fechaCita`, `horaCita` u `observaciones`.

```json
[
  {
    "id": "5d0a…",
    "solicitudId": "7e21…",
    "proveedor": {
      "id": "c3b8…",
      "nombre": "Clínica Ficticia del Valle",
      "tipo": "clinica",
      "departamento": { "codigo": "08", "nombre": "Francisco Morazán" },
      "municipio": { "codigo": "0801", "nombre": "Distrito Central" },
      "especialidades": ["ortopedia_pediatrica"],
      "contacto": { "telefono": "+504 0000-0000", "direccion": "Calle ficticia 1" },
      "activo": true,
      "notas": null
    },
    "especialidad": "ortopedia_pediatrica",
    "fechaCita": "2026-12-17",
    "horaCita": "08:30",
    "estado": "programada",
    "observaciones": null,
    "reemplazaA": null,
    "actualizable": true,
    "creadaEn": "2026-12-03T15:20:00.000Z",
    "actualizadaEn": "2026-12-03T15:20:00.000Z"
  }
]
```

Respuestas de error: `{codigo, mensaje, campos}`. Las rutas autenticadas requieren `Authorization: Bearer <accessToken>`.

**Observación de integración:** el backend de este ZIP sigue identificándose internamente como «vanguardia-backend» y algunos textos de respuesta mencionan Vanguardia. El frontend no lo modifica. Si se cambia esa denominación internamente, coordinar con la persona que mantiene el backend.

**Importante:** el backend incluye MÁS estados que los ocho del prototipo inicial (`EN_EVALUACION`, `PAQUETE_EXTERIOR`, `DERIVADA_HN`, `ATENDIDA_HN`). En etapas posteriores se debe leer el estado real del servidor y mapearlo correctamente, no asumir solo ocho.
