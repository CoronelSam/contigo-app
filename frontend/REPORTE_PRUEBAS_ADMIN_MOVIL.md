# Reporte de pruebas: vista móvil del administrador

**Fecha:** 6 de diciembre de 2026
**Dispositivo:** iOS Simulator, iPhone 13 Pro (390 × 844 pt)
**Build:** `main` @ `64f124e`, modo debug, `API_BASE_URL=http://127.0.0.1:3000/api/v1`
**Backend:** local, con `pnpm db:seed` y `pnpm db:seed:demo`
**Cuenta:** `admin.demo@vanguardia.test` (contraseña de `SEED_DEMO_CONTRASENA`)

## Resumen

Se recorrieron todas las pantallas del rol administrador: panel (51), usuarios (52), roles y permisos (53), catálogos (54), configuración del sistema, plantillas oficiales (55) y reportes (56). Todas cargan y los datos coinciden con lo que devuelve la API (`/admin/resumen` y `/admin/reportes` se revisaron con `curl`). **No hay errores de datos**. Los problemas son de diseño y de experiencia de uso en pantallas angostas.

| # | Prioridad | Pantalla | Problema |
|---|-----------|----------|----------|
| 1 | Alta | Panel (51) | Desbordamiento de 3.7 px en las 4 tarjetas de estadísticas |
| 2 | Alta | Diálogos de usuarios y catálogos | Campos pegados; el texto de error tapa la etiqueta del campo siguiente |
| 3 | Media | Reportes (56) | La gráfica "Casos por mes" arranca en enero y esconde los meses recientes |
| 4 | Media | Barra inferior del panel **y del inicio de la familia** | Las pestañas abren una página nueva en lugar de cambiar de pestaña |
| 5 | Baja | Varias | Detalles de texto y formato (ver sección 5) |
| 6 | Media | Encabezado compartido (`ContigoScaffold`) | Recibe un `title` pero no lo muestra; asignado desde el reporte de la familia (ver "Cambios asignados desde el reporte de la familia") |

Lo que funciona bien: búsqueda y filtros de usuarios, validación de campos obligatorios, detalle de permisos por rol, lista y edición de ítems de catálogo, lista de plantillas y cifras de reportes.

---

## 1. Desbordamiento en las tarjetas del panel — Alta

**Dónde:** [`lib/features/admin/admin_flow.dart:148-188`](lib/features/admin/admin_flow.dart) (`GridView.count`) y `_counter` en la línea 56.

**Qué pasa:** las cuatro tarjetas ("Usuarios registrados", "Solicitudes de atención", "Documentos procesados", "Actividad del sistema") muestran la franja amarilla y negra de Flutter con el mensaje `BOTTOM OVERFLOWED BY 3.7 PIXELS`. La cifra principal queda cortada o tapada.

**Causa:** el grid usa una proporción fija (`childAspectRatio: 1.14`). En un ancho de 390 pt, los títulos ocupan dos líneas y, sumados al ícono, al padding de 16 y a la cifra de 25 pt, el contenido no cabe en la altura de la celda. Con texto del sistema más grande, el desbordamiento crece.

**Cómo reproducir:** iniciar sesión como admin en un iPhone 13 Pro y mirar el panel.

**Sugerencia (cualquiera de estas):**
- Usar una altura fija suficiente en lugar de una proporción, por ejemplo `SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisExtent: 170)`.
- O hacer que la tarjeta se adapte: envolver la cifra en `FittedBox(fit: BoxFit.scaleDown)`, limitar el título con `maxLines: 2` y reducir el padding vertical.
- Comprobar también con el texto del sistema en tamaño grande (accesibilidad).

## 2. Campos pegados en los diálogos — Alta

**Dónde:**
- "Invitar personal": [`lib/features/admin/admin_real_pages.dart:103-150`](lib/features/admin/admin_real_pages.dart)
- "Editar cuenta": [`lib/features/admin/admin_real_pages.dart:206-255`](lib/features/admin/admin_real_pages.dart)
- "Agregar ítem" y "Editar ítem": [`lib/features/admin/admin_catalog_items_page.dart:51-90`](lib/features/admin/admin_catalog_items_page.dart)

**Qué pasa:** los `TextFormField` y `DropdownButtonFormField` van uno tras otro sin separación. Con el borde redondeado del tema, la etiqueta flotante de cada campo se monta sobre el borde inferior del campo anterior. Al pulsar "Enviar invitación" con el formulario vacío, el mensaje **"Correo inválido" queda encima de la etiqueta "Rol"** y no se lee bien.

**Cómo reproducir:** Usuarios → Invitar → Enviar invitación sin llenar nada.

**Sugerencia:**
- Poner `const SizedBox(height: 12)` entre cada campo, o usar un widget común para el espaciado en todos los formularios del admin.
- En "Invitar personal", cuando el correo esté vacío mostrar "Obligatorio" (igual que en Nombres y Apellidos) y dejar "Correo inválido" solo para un formato incorrecto (línea 127).
- En "Editar cuenta", la etiqueta "Motivo del cambio de rol" se corta ("Motivo del cambio de …"). Se puede acortar a "Motivo del cambio" o usar `helperText` (línea 252).

## 3. Gráfica "Casos por mes" esconde los meses recientes — Media

**Dónde:** [`lib/features/admin/admin_real_pages.dart:752-800`](lib/features/admin/admin_real_pages.dart)

**Qué pasa:** con el periodo por defecto (01-01-2026 a hoy), la API devuelve los 12 meses. La gráfica es un `SingleChildScrollView` horizontal de barras de 55 pt, y en pantalla solo caben las de enero a junio, todas en 0. Los 6 casos de la demo son de diciembre y solo aparecen si se desliza la gráfica, algo que nada indica. Arriba dice **"Casos del periodo: 6"** y abajo se ven seis barras en 0, así que parece que los datos no cuadran.

**Sugerencia (cualquiera de estas):**
- Al cargar, desplazar la gráfica hasta el final (`ScrollController` + `jumpTo(maxScrollExtent)` en un `addPostFrameCallback`), para que se vean primero los meses más recientes.
- O ajustar el ancho de cada barra al espacio disponible (`LayoutBuilder` + `Expanded`) para que entren los 12 meses sin scroll.
- Mostrar el año en la etiqueta del mes cuando el periodo abarque dos años (hoy solo dice "01", "02", …).

## 4. La barra inferior no cambia de pestaña — Media

> **Este hallazgo incluye también la barra del inicio de la familia** (hallazgo 5 de `REPORTE_PRUEBAS_FAMILIA_MOVIL.md`). La misma persona corrige las dos barras, con el mismo comportamiento. Detalles al final de este reporte.

**Dónde:** [`lib/features/admin/admin_flow.dart:102-115`](lib/features/admin/admin_flow.dart)

**Qué pasa:** `selectedIndex` está fijo en `0` y `onDestinationSelected` hace `_next(context, pages[n - 1])`, o sea, abre una página nueva. Al tocar "Usuarios", "Catálogos" o "Reportes" aparece una pantalla con flecha de regreso y **la barra inferior desaparece**. Visualmente parece una pestaña, pero funciona como un enlace.

**Sugerencia:** decidir uno de los dos comportamientos:
- **Pestañas reales:** guardar el índice en el estado y mostrar las páginas con un `IndexedStack`, sin salir del `Scaffold` que contiene la barra.
- **Accesos directos:** quitar la barra inferior, porque las mismas opciones ya están en la lista del panel (52–56).

Durante las pruebas, además, algunos toques en la barra se perdían cuando coincidían con la animación de regreso de otra página.

## 5. Detalles menores — Baja

| Pantalla | Detalle | Dónde | Sugerencia |
|----------|---------|-------|------------|
| Roles y permisos | "1 usuarios activos" | `admin_real_pages.dart:554` | Usar singular o plural según el número: `n == 1 ? 'usuario activo' : 'usuarios activos'` |
| Roles y permisos | Al desplegar un rol, la línea divisoria del `ExpansionTile` asoma bajo la tarjeta redondeada | Página de roles | Definir `shape` y `collapsedShape` del `ExpansionTile` (o `Theme` con `dividerColor: Colors.transparent`) |
| Reportes | El botón "Desde: Por defecto" se parte en dos líneas | `admin_real_pages.dart:662` | Texto más corto ("Desde: inicio de año") o `FittedBox` / `maxLines: 1` |
| Configuración | "Artículos de ayuda" muestra el JSON crudo (`{"en":[{"codigo":"como_usar",...`) | `admin_config_values.dart:515-517` (`adminConfigPreview`, caso `json`) | Para `ayuda.articulos` y `contactos.oficiales`, mostrar un resumen legible (p. ej. "3 artículos en español, 3 en inglés") |
| Usuarios | Los correos largos se cortan a media palabra (`familia.demo@vanguardia.te` / `st`) | Lista de usuarios | `maxLines: 1` + `overflow: TextOverflow.ellipsis` en el correo |
| Ítems de catálogo | "Filtrar por tipo de catálogo" es texto libre y hay que saber el código exacto (`ayuda_tecnica`) | `admin_catalog_items_page.dart:181` | Cambiar por un desplegable con los tipos existentes |
| Plantillas | El paquete sale en mayúsculas y sin tilde ("MEXICO", "INTERNACIONAL") | Lista de plantillas | Traducir el código a una etiqueta ("México", "Internacional") |

## Cambios asignados desde el reporte de la familia

Este reporte y el de la familia (`REPORTE_PRUEBAS_FAMILIA_MOVIL.md`) se corrigen en paralelo. Dos cambios de la familia tocan código compartido y **le corresponden a quien corrige este reporte**. En el reporte de la familia están marcados como "no hacer":

### A. Barra inferior del inicio de la familia

**Dónde:** [`lib/features/home/family_home.dart:156-168`](lib/features/home/family_home.dart). `_nav(...)` llama a `_patients`, `_documents` y `_profile`, que hacen `Navigator.push`.

**Qué pasa:** es el mismo problema del hallazgo 4. Al tocar "Mis niños", "Documentos" o "Mi perfil" se abre una página nueva con flecha de regreso y la barra desaparece. Además, "Seguimiento" está en las tarjetas del inicio pero no en la barra.

**Qué hacer:** elegir un solo comportamiento, ya sea pestañas reales con `IndexedStack` o accesos directos, y aplicarlo igual en `admin_flow.dart` y en `family_home.dart`.

### B. `ContigoScaffold` no muestra su título

**Dónde:** [`lib/core/widgets/ui.dart:5-40`](lib/core/widgets/ui.dart).

**Qué pasa:** el widget recibe `title`, pero siempre pinta la marca "CONTIGO · Shriners Honduras". Las pantallas que lo usan no dicen en qué pantalla está la persona.

**Qué hacer:** mostrar `title`, o eliminar el parámetro si no se va a usar. Este widget lo usan 9 pantallas del admin y también las de coordinador, voluntario y médico, así que después del cambio hay que revisar esos encabezados.

**Coordinación:** el responsable de la familia también va a editar `family_home.dart`, en otras zonas: la `SafeArea` y el encabezado del inicio, y el `AppBar` de Documentos. Conviene avisarse antes de hacer merge.

## Verificado sin problemas

- **Búsqueda de usuarios:** "famil" devuelve Familia Demo Uno, Dos y Tres.
- **Validación de "Invitar personal":** marca Nombres y Apellidos como obligatorios (el texto del correo está en el punto 2).
- **Roles:** los conteos coinciden con `/admin/resumen` (3 familias, 1 voluntario, 1 coordinador, 1 administrador), y al desplegar Administrador se listan sus permisos.
- **Panel:** "Documentos procesados: 0" y "Actividad reciente" vacía coinciden con la API (`documentosProcesados: 0`, `actividad: []`).
- **Reportes:** 6 casos en diciembre, tiempo hasta decisión de 3.5 días y rutas Honduras 1 / México 0 / Internacional 1, igual que en `/admin/reportes`.
- **Plantillas:** se muestran las dos plantillas demo activas.

No se probó el envío real de invitaciones ni el guardado de cambios, para no modificar los datos de la demo.
