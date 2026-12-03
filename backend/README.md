# Vanguardia · Backend

API REST y procesos en segundo plano de Vanguardia: reúne la información médica y los documentos de cada niño, sugiere una ruta de atención (Honduras, Hospital Shriners México o programa internacional en Tampa), registra la decisión y da seguimiento al caso.

Node.js 24 · Express 5 · PostgreSQL 17 o superior + Sequelize 6 · pg-boss · almacenamiento en disco (desarrollo) o Cloudflare R2 (servidores) · Zod + OpenAPI 3.1 · Jest.

## Requisitos

- Node.js 24 (ver `.node-version`).
- pnpm (la versión exacta está en `packageManager` de `package.json`). **No uses npm ni yarn.**
- PostgreSQL 17 o superior corriendo en local. Con Homebrew: `brew install postgresql@18` y `brew services start postgresql@18`.

El desarrollo local no usa Docker ni servicios externos: los archivos se guardan en `tmp/almacenamiento`, la cola usa la misma base de datos y el correo y el push son simulados.

## Arranque rápido

```bash
pnpm install
cp .env.example .env
pnpm db:crear
pnpm db:migrate
pnpm db:seed
pnpm dev
```

`pnpm db:seed` carga los datos base: roles y permisos, municipios, catálogos, tipos de documento y requisitos, textos de consentimiento, configuración y reglas de ruta de ejemplo. Para tener cuentas y casos ficticios con los que probar la app: `pnpm db:seed:demo`.

`curl localhost:3000/health` debe responder `200` con `"estado": "operativo"`. En otra terminal, `pnpm worker` procesa los trabajos en cola.

`pnpm db:crear` crea en tu PostgreSQL el rol `vanguardia` y las bases `vanguardia` y `vanguardia_test` (se puede correr varias veces). Usa tu usuario del sistema como administrador; si no es superusuario, define `ADMIN_DATABASE_URL`.

| Pieza         | En desarrollo                                                                             | En servidores                                                                                            |
| ------------- | ----------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Base de datos | PostgreSQL local                                                                          | PostgreSQL 17 o superior                                                                                 |
| Archivos      | Carpeta `tmp/almacenamiento`; la API sirve las URL firmadas en `/archivos-locales/…`      | Bucket privado de Cloudflare R2 por su API S3 (`ALMACENAMIENTO_PROVEEDOR=s3`, obligatorio en producción) |
| Cola          | pg-boss en la misma base                                                                  | Igual                                                                                                    |
| Correo        | Simulado. Opcional: `brew install mailpit` y `CORREO_PROVEEDOR=smtp` con `localhost:1025` | Proveedor SMTP transaccional                                                                             |
| Push          | Simulado                                                                                  | Firebase Cloud Messaging                                                                                 |

Para probar desde un teléfono o emulador, ajusta `API_URL_PUBLICA` (por ejemplo `http://10.0.2.2:3000` en el emulador de Android): con ella se arman las URL firmadas de los archivos.

### Datos de demostración

`pnpm db:seed:demo` (después de `pnpm db:seed`, nunca en producción) carga todo ficticio:

- **Usuarios** `*.demo@vanguardia.test` (tres familias, voluntario, coordinador y administrador) con la contraseña de `SEED_DEMO_CONTRASENA`.
- **Seis casos con su expediente** según su estado: Ana (BORRADOR, secciones a medias), Luis (CAPTURA, fotos capturadas y lo demás pendiente), Sofía (EN_REVISION, expediente completo y documentos por validar), Mateo (EN_EVALUACION, listo para decidir la ruta), Valeria (DERIVADA_HN, con su derivación local) y Diego (ENVIADA al programa internacional, con paquete final y envío).
- **Dos plantillas ficticias**: `demo_solicitud_internacional` (INTERNACIONAL, PDF rellenable con zonas de OCR, vinculada al tipo `solicitud_internacional`) y `demo_formulario_mexico` (MEXICO, por coordenadas). Cada página dice "DEMO — PLANTILLA FICTICIA, NO OFICIAL". No se agregan si ya hay una plantilla real activa para ese paquete.
- **Archivos** (fotos y PDF) generados al sembrar, guardados con el almacenamiento activo bajo `demo/`.

Para probar el paquete y el OCR, entra como coordinador y decide la ruta de Mateo: con MEXICO o INTERNACIONAL ya se puede generar el borrador y, con INTERNACIONAL, capturar `solicitud_internacional` dispara el OCR (con `pnpm worker` corriendo).

Correrlo de nuevo no duplica nada. Para quitarlo todo, también los archivos en disco y lo que se hizo después con los casos y usuarios demo:

```bash
pnpm exec sequelize-cli db:seed:undo --seeders-path src/db/seeders-demo --seed 20261119000101-demo.js
```

Si un dato que no es de demostración depende de un usuario, plantilla o proveedor demo, no borra nada y lo explica: en ese caso usa `pnpm db:reset`. Con `s3` los objetos quedan en el bucket, sin fila que los referencie. Los códigos de caso (`HN-…`) no se reinician.

## Scripts

| Script                                                                  | Qué hace                                                                                                              |
| ----------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| `pnpm dev`                                                              | API con recarga automática                                                                                            |
| `pnpm start`                                                            | API sin recarga                                                                                                       |
| `pnpm worker`                                                           | Proceso de trabajos en cola (OCR, paquete PDF, push, correo)                                                          |
| `pnpm test` / `pnpm test:watch`                                         | Pruebas con Jest contra `vanguardia_test` (se reinicia y migra en cada corrida)                                       |
| `pnpm lint` / `pnpm format` / `pnpm format:check`                       | ESLint y Prettier                                                                                                     |
| `pnpm db:crear`                                                         | Crea el rol y las bases locales si no existen                                                                         |
| `pnpm db:migrate` / `pnpm db:migrate:undo` / `pnpm db:migrate:undo:all` | Migraciones con sequelize-cli                                                                                         |
| `pnpm db:seed`                                                          | Seeders base (roles, permisos, municipios, catálogos, requisitos, configuración)                                      |
| `pnpm db:seed:demo`                                                     | Datos de demostración ficticios (`*.demo@vanguardia.test`, contraseña de `SEED_DEMO_CONTRASENA`); nunca en producción |
| `pnpm db:reset`                                                         | Borra la base local, migra y siembra (se niega en producción y con bases remotas)                                     |
| `pnpm openapi`                                                          | Genera `docs/openapi.json`                                                                                            |

## Variables de entorno

La lista completa, con comentarios, está en `.env.example`. `src/config/env.js` las valida al arrancar y se niega a arrancar con una combinación insegura.

| Variable                                    | Desarrollo                             | Producción                                                                                       |
| ------------------------------------------- | -------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `NODE_ENV`                                  | `development`                          | `production`                                                                                     |
| `DATABASE_URL`                              | PostgreSQL local                       | PostgreSQL 17 o superior                                                                         |
| `JWT_SECRET`                                | Cualquier texto de 32 caracteres o más | Secreto aleatorio y propio de cada servidor                                                      |
| `ALMACENAMIENTO_PROVEEDOR`                  | `disco`                                | `s3`, con `S3_ENDPOINT` (https), `S3_BUCKET`, `S3_ACCESS_KEY` y `S3_SECRET_KEY` de Cloudflare R2 |
| `COLA_PROVEEDOR`                            | `pgboss`                               | `pgboss`                                                                                         |
| `CORREO_PROVEEDOR`                          | `simulado`                             | `smtp`, con `SMTP_HOST` y sus credenciales                                                       |
| `PUSH_PROVEEDOR`                            | `simulado`                             | `fcm`, con `FCM_CREDENCIALES_JSON_BASE64`                                                        |
| `OCR_PROVEEDOR`                             | `simulado`                             | `tesseract` (o `nube` cuando se apruebe), con `OCR_TESSERACT_DATOS` apuntando a archivos locales |
| `CORS_ORIGENES`                             | vacío                                  | Solo los orígenes web que lo necesiten; la app móvil no usa CORS                                 |
| `TRUST_PROXY`                               | `0`                                    | Número de proxies delante de la API, para la IP real en los límites y la auditoría               |
| `DOCS_HABILITADAS`                          | `true`                                 | `false`, salvo en un ambiente de pruebas                                                         |
| `URL_FIRMADA_SEGUNDOS`                      | `300`                                  | `300` (5 minutos)                                                                                |
| `PAQUETE_ENLACE_MINUTOS` / `PAQUETE_MAX_MB` | `60` / `50`                            | Igual, salvo que la organización decida otra cosa                                                |

En producción no se aceptan el almacenamiento en disco, la cola en memoria ni el correo, el push o el OCR simulados: un servidor así no enviaría avisos ni invitaciones, o inventaría valores de OCR, sin dar ningún error.

## Procesos

- **API** (`src/server.js`): Express en `/api/v1`, más `/health`, `/openapi.json` y `/docs` (estos dos solo con `DOCS_HABILITADAS=true`). Encola trabajos con pg-boss en modo productor.
- **Worker** (`src/worker.js`): ejecuta los trabajos de `src/jobs.js` con 3 reintentos y espera exponencial.

Ambos comparten la base de datos; pg-boss usa el esquema `pgboss`. El worker también programa los trabajos periódicos (`PROGRAMADOS` en `src/core/cola/trabajos.js`): hoy, `idempotencia.purgar` borra cada día a las 3:15 (hora de Honduras) las claves de idempotencia vencidas.

### En un servidor

1. `pnpm install --frozen-lockfile` y las variables de producción de la tabla anterior.
2. `pnpm db:migrate` en cada despliegue, antes de levantar la versión nueva. `pnpm db:seed` solo la primera vez: los seeders no pisan lo que el administrador ya cambió.
3. Dos procesos supervisados (systemd, PM2 o lo que use el servidor): `pnpm start` para la API y `pnpm worker`. Se pueden levantar varias copias de cada uno; los límites de intentos de `/auth` se cuentan por proceso.
4. HTTPS en el proxy inverso (Nginx, Caddy o el balanceador) y `TRUST_PROXY` con el número de proxies.
5. `GET /health` para el monitoreo: responde 503 si la base, la cola, el almacenamiento o el OCR no responden.

### Cargar las plantillas y los requisitos reales

Todo se carga con la API de administración (rol administrador). Los cambios quedan en la bitácora.

1. **Tipos de documento** (`POST` y `PATCH /admin/tipos-documento`): nombres y textos de ayuda en español e inglés, categoría y páginas esperadas.
2. **Requisitos por ruta** (`POST` y `PATCH /admin/requisitos-ruta`): qué documentos pide la evaluación, Honduras, México y el programa internacional, en orden y con `obligatorio`. Un requisito se desactiva; nada se borra. La firma de un consentimiento solo se exige si el paquete del caso pide su hoja firmada.
3. **Plantillas oficiales** (`POST /admin/plantillas`, multipart): el PDF oficial, el mapa de campos (`metodo: campo` para PDF rellenables o `coordenadas` para escaneados) y las zonas de OCR. Una versión nueva desactiva la anterior del mismo código sin cambiar los paquetes ya generados. Después, vincula la plantilla a su tipo de documento con `PATCH /admin/tipos-documento/:id` (`plantillaId`).
4. **Catálogos, configuración, reglas y proveedores**: `/admin/catalogos`, `/admin/configuracion` (contactos oficiales, artículos de ayuda y las decisiones de la tabla de pendientes), `/admin/reglas-ruta` (criterios versionados; se activa una versión completa) y `/admin/proveedores-locales`.
5. **Municipios**: viven en `src/db/seeders/data/municipios.csv`. Corregirlos exige un seeder o una migración nueva.

### Copias de seguridad diarias

Se respaldan juntas la base y el bucket: la base guarda qué archivo es de quién y el bucket guarda los archivos.

- **Base de datos**: un `pg_dump --format=custom --no-owner "$DATABASE_URL"` por día, programado en otra máquina, que incluye el esquema `pgboss`. Cifra el archivo antes de sacarlo del servidor, con `age` o `gpg`. Conserva 30 copias diarias y 12 mensuales. Una vez al mes, restaura una copia en una base aparte con `pg_restore --no-owner -d vanguardia_restauracion` y revisa que la API arranque contra ella.
- **Bucket de Cloudflare R2**: una copia diaria a un bucket de otra cuenta de Cloudflare, con `rclone copy` (nunca `sync`, para que un borrado no se propague). Usa un token aparte, de solo lectura en el bucket de la API y de escritura en el de respaldo. El token de la API no debe poder tocar el respaldo.
- Prueba al menos una restauración completa (base más archivos) antes de recibir casos reales.

## Pruebas

- `pnpm test` corre todo contra PostgreSQL real (`vanguardia_test`), con la cola en modo síncrono y el OCR, el push y el correo simulados.
- `src/modules/*/__tests__`: cada módulo.
- `test/e2e`: los recorridos de punta a punta por la API. Son 5: Honduras con fotos, internacional en la app, México, nueva captura del voluntario y sincronización sin conexión. Además hay uno que revisa que los logs no lleven datos del caso.
- `test/integracion`: rutas contra la propiedad de endpoints y OpenAPI, la matriz de seguridad (cada ruta sin token, con cada rol, con una familia ajena y con un voluntario no asignado), las cabeceras de seguridad y las reglas de los textos a la familia.
- `node scripts/listar-rutas.js` lista las rutas por módulo con el permiso que exige cada una. Con `--comparar` las compara con `test/integracion/endpoints.json`.
- `node test/carga/explain.js` siembra 10 000 solicitudes ficticias en la base de pruebas, corre `EXPLAIN ANALYZE` del tablero, la búsqueda, la bandeja y los reportes, y deja la base limpia.
- `test/almacenamiento-r2.test.js` prueba el adaptador contra un bucket de R2 de pruebas; solo corre con las variables `R2_PRUEBA_*`.

## Pendientes de la organización

Cada decisión quedó con el valor más seguro y se cambia sin tocar código, salvo donde se indica.

| Decisión                                                                       | Valor actual                                                        | Dónde se cambia                                                                                   |
| ------------------------------------------------------------------------------ | ------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| Quién decide la ruta: médico evaluador o comité, y si hace falta un quinto rol | El coordinador registra el dictamen (`solicitud.confirmar_destino`) | Permisos en `src/db/seeders/data/permisos.json`; un rol nuevo exige una migración                 |
| Criterios entre Honduras y el exterior, y entre México y Tampa                 | 2 reglas de ejemplo; lo normal es `POR_EVALUAR`                     | `/admin/reglas-ruta`                                                                              |
| Proveedores en Honduras y requisitos de Honduras                               | Ninguno                                                             | `/admin/proveedores-locales` y `/admin/requisitos-ruta`                                           |
| Requisitos exactos del paquete internacional y del de México                   | Los del seed, por confirmar                                         | `/admin/requisitos-ruta` y `/admin/tipos-documento`                                               |
| Varias solicitudes abiertas por niño                                           | No                                                                  | `solicitudes.permitir_multiples_abiertas`                                                         |
| Exigir el correo verificado para entrar                                        | No                                                                  | `auth.exigir_correo_verificado`                                                                   |
| Varios voluntarios en un caso                                                  | Sí                                                                  | `asignaciones.varios_voluntarios`                                                                 |
| El voluntario en el chat                                                       | No participa                                                        | `PARTICIPANTES_CHAT` en `src/modules/comunicacion/chat.js` y el permiso `mensaje.enviar` (código) |
| Consentimientos con firma y si la firma pendiente bloquea el paquete           | Los 4; bloquea                                                      | `consentimientos.requieren_firma` y `paquete.bloquear_firmas_pendientes`                          |
| Consentimiento que exige cada sección y cada anexo del paquete                 | Divulgación de información médica para lo médico                    | `paquete.consentimiento_secciones` y `paquete.consentimiento_anexos`                              |
| Umbral de confianza del OCR                                                    | 0,80                                                                | `ocr.umbral_confianza`                                                                            |
| Proveedor de OCR en la nube y aprobación para enviarle datos de menores        | Ninguno; Tesseract en el servidor                                   | `OCR_PROVEEDOR`                                                                                   |
| Estados que el tablero oculta sin filtro                                       | Borradores y casos terminados                                       | `tablero.estados_ocultos`                                                                         |
| Si el niño no asiste a la cita                                                 | El caso queda derivado para reprogramar                             | `PATCH /derivaciones-locales/:id` con `volverAEvaluacion`                                         |
| La familia edita los datos del niño después del envío                          | No                                                                  | `ESTADOS_EDITABLES` en `src/modules/familias/familias.util.js` (código)                           |
| Política de conservación de casos cerrados o denegados                         | Sin implementar: nada se borra                                      | Por definir                                                                                       |

**Materiales que faltan**: el manual de usuario; los PDF oficiales (solicitud internacional de 20 páginas y paquete de México de 11), con sus mapas de campos y zonas de OCR; la lista exacta de requisitos de cada paquete; el catálogo oficial de municipios para verificar el CSV; los textos legales de los 4 consentimientos en español e inglés; los contactos oficiales y los artículos de ayuda; las credenciales de FCM y SMTP; y un bucket de R2 de pruebas con su token para la prueba de integración.

## Estructura

```
src/
├── app.js · server.js · worker.js · routes.js · jobs.js
├── config/         # env.js (variables validadas con Zod) y database.js (sequelize-cli)
├── db/             # migrations/, seeders/ (+ data/), seeders-demo/ y semillas/ (carga reutilizable)
├── models/         # un modelo por tabla (43); asociaciones y sus alias en index.js
├── openapi/        # Zod extendido (zod.js) y registro de rutas (registro.js)
├── core/           # errores, http, logger, auth, almacenamiento, cola, salud…
└── modules/<modulo>/   # un router de Express por módulo de negocio
test/               # setup de Jest; helpers (limpiarBase, tokenPara) y factories
```

## Convenciones de la API

- JSON en camelCase; base de datos en snake_case.
- Errores: `{ "codigo": "UPPER_SNAKE", "mensaje": "…", "campos": { "campo": "CODIGO" } }`. La app traduce por `codigo`.
- Paginación: `?page=&limit=` (máximo 100) → `{ datos, paginacion: { page, limit, total } }`.
- Cada router define rutas completas relativas a `/api/v1`. Los middlewares de autenticación y permisos van en cada ruta, nunca con `router.use()`.
- Los esquemas importan `z` desde `src/openapi/zod.js` y cada endpoint se documenta con `registrarRuta()` de `src/openapi/registro.js`.
- Los logs nunca incluyen cuerpos de petición, query strings, tokens ni contraseñas.

## Núcleo compartido (`src/core`)

```js
router.get(
  '/solicitudes/:id/algo',
  requiereAuth,
  requierePermiso('solicitud.leer'),
  async (req, res) => {
    const solicitud = await obtenerSolicitudConAcceso(req.usuario, req.params.id); // 404 sin relación
    // ...
  },
);
```

| Pieza                    | Qué ofrece                                                                                                                                                                                     |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `core/auth`              | `requiereAuth` (JWT + sesión vigente + usuario activo → `req.usuario`) y `requierePermiso(...codigos)`                                                                                         |
| `core/acceso`            | `obtenerSolicitudConAcceso`, `obtenerPacienteConAcceso`, `filtroSolicitudesVisibles`, `puedeEditar` / `exigirEdicion`, `usuariosFamiliaDe`, `coordinadoresDe`                                  |
| `core/estados`           | `cambiarEstado` (única forma de cambiar el estado: valida transición y rol, historial, bitácora, notificaciones y evento), `registrarCreacion`, `actualizarCamposRuta`, `transicionesPosibles` |
| `core/expediente`        | Lista única de secciones y `estadoExpediente` (faltantes y `listoParaConfirmar` por etapa)                                                                                                     |
| `core/archivos`          | `guardarArchivo` (tipo por contenido, hash, dimensiones), `urlFirmada` (registra el acceso), `subidaEnMemoria` (multer)                                                                        |
| `core/notificaciones`    | `notificar` (bandeja en el idioma de cada usuario + push en cola) y las plantillas es/en                                                                                                       |
| `core/correo`            | `enviarCorreo`, `encolarCorreo` y plantillas es/en; en desarrollo los correos simulados quedan en `tmp/correos`                                                                                |
| `core/auditoria`         | `registrarBitacora`, `auditarCambio`, `registrarAcceso` (usuario e IP salen del contexto)                                                                                                      |
| `core/eventos`           | `emitirTrasCommit` y `suscribir` (lista cerrada de eventos)                                                                                                                                    |
| `core/http/idempotencia` | Middleware `idempotente()` para `Idempotency-Key`                                                                                                                                              |
| `core/contexto`          | Usuario, IP y dispositivo de la petición con AsyncLocalStorage                                                                                                                                 |

En pruebas: `appDePrueba(router)` de `test/helpers/app.js` monta un router con el mismo andamiaje que la API.

## Base de datos

- 43 tablas creadas con migraciones de sequelize-cli (`src/db/migrations`), todas reversibles. Llaves UUID con `gen_random_uuid()`, salvo departamentos y municipios (código oficial).
- Las listas cerradas son `VARCHAR` + `CHECK`; los valores permitidos están en `Modelo.VALORES` y en `src/core/estados/constantes.js`. Una prueba comprueba que coincidan con la base.
- Búsqueda de pacientes sin acentos: columna generada `pacientes.nombre_busqueda` con índice trigram (no está en el modelo; consúltala con `sequelize.col('nombre_busqueda')`).
- El código de caso sale de la secuencia `solicitud_codigo_seq`.
- Catálogo de 298 municipios en `src/db/seeders/data/municipios.csv`, pendiente de verificar contra la fuente oficial.

## Notas

- **Pruebas y ESM**: algunas dependencias (pg-boss) solo se distribuyen como módulos ES. `pnpm test` activa `--experimental-vm-modules` para que Jest pueda cargarlas con `require`.
- **Proveedores en pruebas**: cola, almacenamiento, correo, push y OCR usan adaptadores en memoria o simulados, sin importar el `.env`. La base de pruebas sí es PostgreSQL real.
- **Scripts de instalación**: pnpm solo permite compilar `argon2` (ver `allowBuilds` en `pnpm-workspace.yaml`).
- **Datos**: nunca uses datos reales de pacientes en seeders, pruebas ni demostraciones.
