# CONTIGO Web — sitio institucional

Sitio público informativo construido con **Vue 3 + Vite + Vue Router + Tailwind CSS**. Proyecto autónomo `/web` para situarlo junto a `/frontend` (Flutter) y `/backend` (API). No reemplaza ni accede al sistema privado de expedientes.

## Requisitos

- Node.js **20.19+ o 22+** (recomendado Node 22 LTS).
- npm y acceso a `registry.npmjs.org`.

## Instalar y ejecutar

Desde la raíz del repositorio:

```bash
cd web
npm install
npm run dev
```

Abrir `http://localhost:5173` (Vite puede mostrar otro puerto si está ocupado).

```bash
npm run build     # producción: genera dist/
npm run preview   # vista previa local de dist/
npm test          # comprobaciones de estructura, sin navegador
```

**Nota sobre el despliegue:** el alojamiento debe devolver `index.html` para rutas desconocidas (historial de Vue Router), excepto archivos estáticos. Ejemplo Netlify: `/* /index.html 200`. En Vercel se puede usar una regla equivalente en la configuración del hosting.

## Páginas

| Ruta | Vista |
|---|---|
| `/` | `HomeView.vue` |
| `/sobre-contigo` | `AboutView.vue` |
| `/como-funciona` | `HowItWorksView.vue` |
| `/nuestro-impacto` | `ImpactView.vue` |
| `/contacto` | `ContactView.vue` |
| Cualquier otra | `NotFoundView.vue` |

## Contacto y datos institucionales

La primera versión **no incluye backend de contacto**. Para evitar simular envíos y no captar información clínica, el formulario solo prepara un correo mediante `mailto:` cuando se proporciona un **correo autorizado**. No guarda ni envía información desde la web, y comunica su estado explícitamente.

Para habilitarlo:

1. Copiar `.env.example` a `.env`.
2. Configurar `VITE_CONTACT_EMAIL=correo-verificado@dominio-institucional...` (no publicar contactos ficticios).
3. Reiniciar `npm run dev`.

Si no hay correo validado, el botón queda deshabilitado y se presenta una explicación clara. Los enlaces a redes sociales se muestran **solo si** se configuran `VITE_SOCIAL_INSTAGRAM`, `VITE_SOCIAL_FACEBOOK` o `VITE_SOCIAL_LINKEDIN` como URL HTTPS válida. Variables `VITE_` son **públicas y visibles en el bundle**, por lo tanto nunca contienen secretos ni tokens.

## Diseño y recursos visuales

- Paleta: vino `#762D43`, rosa `#B7808F`, crema `#F5EEE5`, blanco `#FFFFFF`, dorado `#C7A56B`.
- Tipografía: Poppins (títulos), Inter (cuerpo), con fallbacks de sistema.
- Breakpoints: 320–639 móvil; 640–1023 tablet; 1024+ escritorio.
- Navegación responsive, FAQ accesible, estados de formulario y movimiento reducido por `prefers-reduced-motion`.
- La fotografía `familia-conceptual.png` es una **ilustración generada**, no representa familias beneficiarias reales ni puede atribuirse a Shriners u otras instituciones. Sustituir por fotografía autorizada antes del lanzamiento público.
- Los tres mockups de “Cómo funciona” son representaciones en CSS y se identifican como tales. Reemplazar por capturas reales y anonimizadas cuando sean aprobadas.
- `app-referencia.png` es un recurso gráfico de diseño no utilizado en la web publicada; se conserva como referencia local.

## Arquitectura

```text
web/
├── .env.example
├── .gitignore
├── index.html
├── package.json
├── vite.config.js
├── tailwind.config.js
├── postcss.config.js
├── public/
│   └── favicon.svg
├── src/
│   ├── App.vue
│   ├── main.js
│   ├── assets/images/
│   ├── components/
│   │   ├── base/
│   │   ├── navigation/
│   │   ├── sections/
│   │   ├── faq/
│   │   ├── contact/
│   │   └── feedback/
│   ├── composables/
│   ├── data/
│   ├── layouts/
│   ├── router/
│   ├── styles/
│   └── views/
└── tests/
```

Los textos de misión, visión y colaboración son **propuestas editoriales** y deben validarse institucionalmente antes de publicarse. No afirmar alianzas ni cifras sin documentos aprobados. **CONTIGO no garantiza atención, aprobación, cita o traslado médico**.

## Qué no incluye

No contiene login, roles, registro de pacientes, historial médico, OCR, carga de documentos, conexión con `/backend` ni funcionalidades operativas de la app Flutter. Pinia se omitió intencionalmente: todas las interacciones públicas utilizan estado local; puede incorporarse si surge una necesidad transversal real.

## Antes de publicar

Confirmar textos institucionales, nombres y logos autorizados, aviso de privacidad y condiciones cuando correspondan, fotografías consentidas, correo, enlaces oficiales, y verificar accesibilidad/navegación en navegadores y dispositivos reales.
