# CONTIGO — Frontend móvil (Flutter)

**Aplicación móvil basada en los prototipos oficiales 01–56.** La carpeta `frontend/` consume la API existente en `backend/`; no duplica reglas de negocio ni permisos del servidor.

## 1. Integración sin tocar el backend

En tu repositorio clonado de GitHub `contigo-app/` deben quedar **dos carpetas hermanas**:

```text
contigo-app/
├── backend/          ← EXISTENTE, NO MODIFICAR
├── frontend/         ← COPIAR ESTA CARPETA AQUÍ
└── .github/          ← EXISTENTE, NO MODIFICAR
```

Extrae el ZIP recibido y coloca **solo la carpeta `frontend/`** junto a `backend/`. No reemplaces la carpeta backend ni el `.git` del repositorio.

## 2. Requisitos

- macOS o Windows, Flutter 3.38 o posterior (Dart 3.10+), Android Studio y su Android SDK; para iOS en Mac, Xcode.
- Un emulador Android o teléfono real; conexión al backend en ejecución.
- Backend configurado previamente por el compañero. **No ejecutes migraciones ni `db:reset` para probar el frontend**.

En una terminal en la raíz de `contigo-app`:

```bash
flutter doctor
cd frontend
flutter create --project-name contigo_frontend --platforms=android,ios .
flutter pub get
flutter devices
```

`flutter create` agrega las carpetas de plataforma Android/iOS y recursos generados que no se incluyeron en el ZIP, para evitar fijar versiones de herramientas ajenas a tu equipo. **No uses `--overwrite`** si ya existe código propio.

### Android y backend HTTP en desarrollo

El backend local de tu compañero usa `http://...:3000`. Android puede bloquear tráfico HTTP no cifrado. Solo para builds de **desarrollo** que conecten al backend HTTP (emulador o teléfono), en `frontend/android/app/src/main/AndroidManifest.xml`, coloca `android:usesCleartextTraffic="true"` dentro de `<application ...>` y asegúrate de tener:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

en el elemento `<manifest>` (fuera de `<application>`). En producción se debe usar **HTTPS** y quitar el permiso de tráfico no cifrado. Para iOS se debe configurar temporalmente una excepción ATS de desarrollo, o preferir una URL HTTPS de pruebas.

## 3. Ejecutar

**Emulador Android:**

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

**Teléfono Android por Wi-Fi:** usa la dirección IP local del equipo que ejecuta el backend; `localhost` en el teléfono apunta al teléfono, NO a tu Mac.

```bash
flutter run --dart-define=API_BASE_URL=http://IP_DE_TU_COMPUTADORA:3000/api/v1
```

El equipo y el teléfono deben estar en la misma red; asegúrate de que la API escucha en una interfaz accesible, que el firewall permite el puerto y de que el backend está levantado. HTTP remoto se permite solo en modo debug para estas pruebas; los builds de producción requieren HTTPS. No cambies archivos del backend sin coordinarlo.

**Teléfono Android por USB (cuando `adb reverse` está configurado):**

```bash
adb reverse tcp:3000 tcp:3000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
```

El valor se configura en la ejecución; **no** guardes URL ni contraseñas reales en código fuente. La API del backend monta todos sus módulos en `/api/v1`.

**Con archivo de configuración (recomendado para la prueba conjunta):** copia el ejemplo y completa los valores. `config/contigo.dev.json` está en `.gitignore`, así que no se sube al repositorio.

```bash
cp config/contigo.dev.example.json config/contigo.dev.json
```

```bash
flutter run --dart-define-from-file=config/contigo.dev.json
```

| Clave | Valor |
| --- | --- |
| `API_BASE_URL` | `http://127.0.0.1:3000/api/v1` (simulador iOS), `http://10.0.2.2:3000/api/v1` (emulador Android) o `http://IP_DE_TU_COMPUTADORA:3000/api/v1` (teléfono) |
| `CONTIGO_TERMS_URL` y `CONTIGO_PRIVACY_URL` | Direcciones **HTTPS** de los términos y del aviso de privacidad que aprobó la organización |
| `CONTIGO_TERMS_VERSION` | Versión de esos documentos, por ejemplo `2026-11`; el backend la guarda al registrar la cuenta |

Sin las tres claves legales, el registro usa los **términos y la política de privacidad de demostración** del MVP ([`legal_demo_documents.dart`](lib/features/access/legal_demo_documents.dart)): se leen dentro de la app, se marcan como no oficiales y el backend guarda la versión `demo-2026-12`. Al configurar las tres claves, la app usa los documentos oficiales. Para un build de producción que nunca debe usar la demostración, agrega `--dart-define=CONTIGO_LEGAL_DEMO=false`: sin documentos oficiales, el registro queda deshabilitado. Iniciar sesión con usuarios ya creados, como los `*.demo@vanguardia.test`, no necesita esas claves.

## 4. Flujos implementados

| Pantallas | Estado de esta entrega |
| --- | --- |
| 01–06 Acceso | Bienvenida, idioma, inicio/registro de sesión, recuperación y restablecimiento de contraseña, perfil y cierre de sesión |
| 07–12 Familia | Inicio, registro y selección de niños, responsables legales, solicitud y modalidad |
| 13–21 Formulario médico | Secciones médicas, profesional, consentimientos oficiales, guardado y resumen del expediente |
| 22–29 Documentos | Checklist del caso, captura/subida de páginas, revisión humana y envío idempotente |
| 30–34 Seguimiento | Estado e historial, mensajes, notificaciones, correcciones y ayuda |
| 35–41 Voluntariado | Casos asignados, captura, revisión/corrección de OCR y solicitud de recaptura |
| 42–50 Coordinación | Tablero, validación, destino, generación/revisión de paquete PDF, envío y respuesta |
| 51–56 Administración | Panel, usuarios, roles, catálogos, tipos de documento, plantillas y reportes |

Las pantallas consumen datos y acciones del backend; la disponibilidad de cada acción depende de los permisos y el estado que devuelve la API. El coordinador y el voluntario abren los PDF reales mediante el visor disponible en el dispositivo usando enlaces firmados de corta duración.

## 5. Estructura

```text
frontend/
├── pubspec.yaml
├── analysis_options.yaml
├── README.md
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── api/api_client.dart
│   │   ├── auth/session.dart
│   │   ├── theme/contigo_theme.dart
│   │   └── widgets/ui.dart
│   └── features/
│       ├── access/ · home/ · pacientes/ · solicitudes/
│       ├── medico/ · documentos/ · seguimiento/
│       ├── voluntario/ · coordinador/ · admin/
│       └── perfil/
└── test/
```

Se organiza por funcionalidades, con cliente API, sesión segura, idioma y componentes compartidos en `core/`.

## 6. Pruebas iniciales

```bash
flutter analyze
flutter test
```

La suite cubre tema, idioma, documentos legales, selección persistida del niño y estados de solicitud. `flutter test` se ejecuta desde `frontend/`. `flutter analyze` no presenta errores de compilación, pero el SDK actual puede reportar avisos informativos de estilo que deben revisarse.

Pasos de prueba manual: abrir app → seleccionar español → crear cuenta o entrar → abrir Mis niños → registrar niño → registrar tutor → crear solicitud → guardar modalidad → cerrar e iniciar sesión → verificar que los datos persisten en el backend.

## 7. Seguridad y limitaciones para producción

- Los datos de salud de niños son sensibles: usa exclusivamente datos ficticios para desarrollo.
- El refresh token se guarda con `flutter_secure_storage`; el access token permanece en memoria y las renovaciones concurrentes comparten una sola petición.
- Para habilitar el registro, configura `CONTIGO_TERMS_URL`, `CONTIGO_PRIVACY_URL` y `CONTIGO_TERMS_VERSION` con los documentos HTTPS y la versión aprobados por la organización. Sin esa configuración, la aplicación bloquea el registro en vez de inventar una aceptación legal.
- La vista previa PDF abre enlaces firmados en el visor externo del dispositivo; no se embebe un visor PDF en Flutter.
- Para un despliegue real se requiere HTTPS, URLs de API adecuadas al dispositivo, documentos legales vigentes y pruebas funcionales contra un backend de pruebas configurado.
- No se modificó ninguna ruta, migración, modelo o configuración del backend.
