# CONTIGO — Frontend móvil (Flutter)

**Aplicación móvil de CONTIGO para la gestión y seguimiento de solicitudes de atención de familias en Honduras.**

> **Estado del proyecto (29 de noviembre de 2026):** el frontend de las **Etapas 1–4 (pantallas 01–29)** cuenta con código desarrollado; se preparó una actualización para las **Etapas 5–6 (pantallas 30–41)**, cuya integración y pruebas locales deben confirmarse. Las **Etapas 7–8 (pantallas 42–56)** siguen pendientes. La existencia de una pantalla no significa que su flujo haya sido probado ni que todas las funciones de backend estén listas.

La carpeta `frontend/` se desarrolla de forma separada del `backend/` compartido. Los cambios de Flutter deben ajustarse a los contratos de la API existente, sin modificar rutas, migraciones ni modelos de backend sin coordinación con el equipo.

## 1. Organización del repositorio

```text
contigo-app/
├── backend/                   # API, base de datos y lógica del servidor
├── frontend/                  # Aplicación móvil Flutter
│   ├── assets/
│   ├── ios/
│   ├── lib/
│   ├── test/
│   ├── pubspec.yaml
│   ├── README.md               # Este documento
│   ├── CONTRATOS_API.md
│   └── PLAN_DE_TRABAJO.md
└── .github/
```

**No copies un repositorio nuevo encima del existente** ni reemplaces `.git/` o `backend/` para incorporar actualizaciones del frontend. Los archivos `LEEME_ETAPA_2.md`, `LEEME_INSTALACION_ETAPAS_3_4.md` y `LEEME_ETAPAS_5_6.md` son guías de instalación opcionales: **no sustituyen este README**.

## 2. Requisitos

- Flutter SDK y Dart instalados (verificar con `flutter doctor`).
- Para iOS: macOS, Xcode, simulador y configuración de firma si se utiliza un equipo físico.
- Para Android: Android Studio/Android SDK y un emulador o equipo compatible.
- Acceso a una instancia autorizada del backend y su base de datos **solo cuando se prueben funciones reales**.
- Utilizar **datos ficticios** para las pruebas; no guardar expedientes médicos reales de niños en entornos de desarrollo.

En un equipo que ya tenga la carpeta `frontend/` y las plataformas `ios/` o `android/` configuradas, **no vuelvas a ejecutar `flutter create` innecesariamente**.

## 3. Preparación y ejecución

Abre una terminal en la **carpeta `contigo-app/frontend`**:

```bash
flutter doctor
flutter pub get
flutter devices
flutter analyze
flutter test
```

### Simulador iOS en la misma Mac que el backend

El iPhone 13 Pro usado durante el desarrollo tenía este identificador (puede cambiar):

```bash
flutter run -d 2CBBDF73-BFD5-4B07-8384-AA72787FC321 --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
```

Si el identificador cambió, consulta `flutter devices`. Para utilizar el login y guardar información real de prueba, el backend debe estar iniciado y disponible en el puerto 3000. `127.0.0.1` funciona en el simulador de iOS para el servidor de la misma Mac; en un teléfono físico debe configurarse una URL accesible desde ese equipo.

### Emulador Android

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

### Dispositivo físico

Configura `API_BASE_URL` con una URL HTTPS de pruebas o la IP local del equipo que ejecuta la API, si corresponde, y verifica conexión, firewall y permisos. No escribas contraseñas ni tokens en el código.

**HTTP en desarrollo:** Android e iOS pueden requerir ajustes específicos de seguridad de transporte para conectarse a una API local sin HTTPS. Estas excepciones son únicamente para desarrollo; producción debe usar HTTPS.

> **Importante:** no uses comandos destructivos de base de datos como `db:reset` para probar las pantallas.

## 4. Avance del frontend por etapas

| Etapa | Pantallas | Módulo | Estado de trabajo |
| --- | --- | --- | --- |
| 1 | 01–06 | Acceso general: bienvenida, idioma, login, registro, recuperación, perfil | Código desarrollado; algunas funciones requieren backend y pruebas |
| 2 | 07–12 | Inicio familiar, niños, responsable legal, solicitud y modalidad | Código desarrollado; conectado a API existente |
| 3 | 13–21 | Formulario médico digital, profesional de salud, consentimientos y resumen | Código desarrollado; requiere verificación funcional y visual |
| 4 | 22–29 | Documentos, captura, carga, estados y envío a revisión | Código desarrollado; requiere verificación funcional y visual |
| 5 | 30–34 | Seguimiento familiar, detalle, mensajes, citas y consulta de cierre | Actualización preparada; **confirmar instalación y pruebas** |
| 6 | 35–41 | Panel del voluntario, casos, OCR, correcciones y nueva captura | Actualización preparada; **confirmar instalación y pruebas** |
| 7 | 42–50 | Coordinador, validación, paquete y respuesta clínica | Pendiente |
| 8 | 51–56 | Administrador, usuarios, catálogos, estadísticas y bitácora | Pendiente |

### Etapa 1 — Acceso y perfil (01–06)

- Bienvenida y selección de idioma. El español es la interfaz principal; la traducción completa a inglés está pendiente.
- Inicio de sesión: `POST /auth/login`.
- Registro: `POST /auth/register`.
- Recuperación: `POST /auth/password/forgot`; la experiencia completa de restablecimiento debe verificarse.
- Perfil: `GET /me`; cambio de contraseña con `PATCH /me/password`; cierre de sesión.
- Persistencia del refresh token mediante `flutter_secure_storage`; el access token se mantiene en memoria.

### Etapa 2 — Gestión familiar (07–12)

- Inicio familiar: `GET /me/resumen`.
- Mis niños y registro: `GET /pacientes`, `POST /pacientes`.
- Catálogos de departamentos, municipios y parentescos desde la API.
- Responsables legales: `POST /pacientes/:id/tutores`.
- Nueva solicitud: `POST /solicitudes`.
- Modalidad de captura: `PUT /solicitudes/:id/modalidad`, con `app` (llenado digital) o `fotos` (captura del formulario).
- Se deben respetar las validaciones de duplicados y la regla de solicitud abierta existente.

### Etapa 3 — Solicitud médica digital (13–21)

- Seis secciones de formulario basadas en los esquemas JSON de `assets/esquemas/v1/`: información médica, embarazo y nacimiento, antecedentes médicos, medicamentos y alergias, crecimiento y movilidad, y educación.
- Carga y guardado de respuestas por sección con las rutas del backend.
- Control de versión mediante cabecera `If-Match` en actualizaciones, para prevenir sobrescrituras.
- Registro de profesional de salud, lectura del texto de consentimientos, decisiones y resumen médico.
- **Pendiente de confirmar:** compilación, navegación y presentación visual completa en el simulador; validación funcional con casos ficticios.

### Etapa 4 — Documentos y digitalización (22–29)

- Lista dinámica de documentos requeridos para la solicitud; evita asumir un mismo paquete fijo para todas las familias.
- Selección de cámara o archivo, revisión de páginas y carga de imágenes/documentos a la API.
- Finalización de captura, consulta de estados y resumen de requisitos.
- Envío de solicitud a revisión según las validaciones del servidor.
- **El OCR no se considera validado automáticamente**: la revisión humana de campos corresponde al flujo del voluntario.
- **No afirmar todavía** que estén listos el recorte automático, la detección de bordes o el OCR completo de extremo a extremo; requieren comprobación adicional.

### Etapa 5 — Seguimiento familiar (30–34)

- Selección del caso familiar y seguimiento cronológico con `GET /solicitudes/:id/seguimiento`.
- Detalle del expediente mediante `GET /solicitudes/:id`, observaciones y citas disponibles.
- Pantalla de mensajes/notificaciones **solo informativa** mientras no existan endpoints de comunicación.
- Consulta del estado de cierre: **no permite cerrar un caso sin ruta ni autorización apropiadas**.
- **Estado:** actualización Flutter preparada; comprobar que esté copiada e integrada en la versión local.

### Etapa 6 — Voluntario (35–41)

- Inicio y casos asignados: `GET /voluntario/resumen`, `GET /voluntario/casos`.
- Consulta de requisitos y documentos, páginas y extracciones OCR.
- Revisión y corrección de campos OCR; confirmación de revisión tras completar los campos.
- Historial de solicitudes de corrección y solicitud de una nueva captura con motivo permitido por la API.
- **No confundir revisión de OCR con validación definitiva del expediente**, que pertenece al coordinador.
- **Estado:** actualización Flutter preparada; comprobar permisos, navegación y pruebas con un usuario voluntario autorizado.

## 5. Estructura de código relevante

```text
frontend/
├── assets/
│   └── esquemas/v1/                  # JSON de secciones médicas
├── lib/
│   ├── main.dart                     # Inicio y navegación según rol
│   ├── core/
│   │   ├── api/api_client.dart       # Cliente HTTP/API
│   │   ├── auth/session.dart         # Autenticación y estado de sesión
│   │   ├── theme/contigo_theme.dart  # Identidad visual
│   │   └── widgets/ui.dart           # Componentes comunes
│   └── features/
│       ├── access/access_screen.dart
│       ├── home/family_home.dart
│       ├── pacientes/patients_page.dart
│       ├── solicitudes/new_request_page.dart
│       ├── perfil/profile_page.dart
│       ├── medico/medical_flow.dart
│       ├── documentos/documents_flow.dart
│       ├── seguimiento/family_followup.dart  # Etapa 5
│       └── voluntario/volunteer_flow.dart     # Etapa 6
├── test/
├── pubspec.yaml
├── CONTRATOS_API.md
└── PLAN_DE_TRABAJO.md
```

Las carpetas de las Etapas 5 y 6 aparecen en esta estructura **si ya se integró la actualización**. Las guías de instalación pueden conservarse fuera de `lib/` o en una carpeta de documentación, pero no son necesarias para ejecutar la aplicación.

## 6. Validación de las etapas

Ejecuta en `frontend/`:

```bash
dart format lib
flutter analyze
flutter test
```

Antes de confirmar una etapa como terminada:

1. Verificar que no existan errores de compilación.
2. Ejecutar en simulador y revisar cada pantalla contra los prototipos (textos, colores, márgenes, desplazamiento y botones).
3. Comprobar con datos ficticios y usuarios de prueba que cada rol acceda solo a lo autorizado.
4. Validar los flujos de API, errores de red, guardado, recuperación y estados de documentos.
5. Registrar funciones pendientes y actualizar esta tabla de avances.

**Estado de pruebas:** este README no certifica que `flutter analyze`, `flutter test` o las 56 pantallas hayan superado todas las comprobaciones. La compilación y las pruebas deben ejecutarse en la computadora de desarrollo.

## 7. Seguridad y límites

- Los expedientes pueden contener datos sensibles de menores: nunca usar datos reales en demos ni publicarlos en GitHub.
- No subir `.env`, contraseñas, tokens, llaves, documentos médicos ni capturas con información personal.
- En producción son necesarios HTTPS, privacidad y términos legales vigentes, controles de autorización y verificación de la seguridad de archivos, OCR y sesiones.
- Los textos legales deben corresponder a documentos oficiales aprobados; no utilizar versiones inventadas.
- Un documento capturado o procesado por OCR **no equivale a uno validado**.
- El frontend no concede permisos de voluntario, coordinador o administrador; el servidor debe verificar el rol y las autorizaciones en cada operación.
- Evitar cambios de backend sin coordinación con el compañero responsable.

## 8. Actualización del README con cada etapa

Este es **el único README principal del frontend**. Al integrar nuevas etapas, actualizar la tabla de la sección 4, añadir sus rutas/archivos y anotar las pruebas realizadas y pendientes. Las guías `LEEME_...` son auxiliares, no necesitan acumularse en la raíz del proyecto.

**Próximo desarrollo:** Etapa 7 (42–50, coordinador) y Etapa 8 (51–56, administrador). Posteriormente, prueba de navegación completa, ajustes visuales de los 56 prototipos y documentación final.
