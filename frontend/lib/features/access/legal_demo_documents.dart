/// Términos y aviso de privacidad **de demostración** para el MVP.
///
/// No son documentos aprobados por el responsable legal: solo permiten probar el
/// registro mientras no existan las versiones oficiales publicadas en HTTPS.
/// Al configurar `CONTIGO_TERMS_URL`, `CONTIGO_PRIVACY_URL` y
/// `CONTIGO_TERMS_VERSION`, la app usa los oficiales y deja de mostrar estos.
class LegalDemoDocument {
  const LegalDemoDocument({required this.title, required this.sections});
  final String title;
  final List<(String, String)> sections;
}

class LegalDemoDocuments {
  LegalDemoDocuments._();

  /// Versión que se guarda en el backend (máximo 20 caracteres).
  static const version = 'demo-2026-12';

  static LegalDemoDocument terms(String language) =>
      language == 'en' ? _termsEn : _termsEs;

  static LegalDemoDocument privacy(String language) =>
      language == 'en' ? _privacyEn : _privacyEs;

  static const _termsEs = LegalDemoDocument(
    title: 'Términos y condiciones (demostración)',
    sections: [
      (
        'Aviso',
        'Este documento es una versión de demostración para el MVP de CONTIGO. '
            'No tiene validez legal y será reemplazado por los términos oficiales '
            'aprobados por la organización antes del lanzamiento.'
      ),
      (
        '1. Objeto del servicio',
        'CONTIGO ayuda a familias a reunir la información médica y los documentos '
            'necesarios para solicitar atención para niñas y niños. La plataforma '
            'coordina el trabajo de familias, voluntarios, coordinadores y '
            'profesionales de la salud.'
      ),
      (
        '2. Cuenta de usuario',
        'Debes proporcionar datos verdaderos y mantener tu contraseña en secreto. '
            'Eres responsable de la actividad realizada con tu cuenta. Puedes '
            'solicitar su cierre en cualquier momento.'
      ),
      (
        '3. Uso permitido',
        'Usa CONTIGO solo para gestionar solicitudes de atención reales de niñas y '
            'niños bajo tu responsabilidad legal. No subas información de terceros '
            'sin autorización ni contenido falso.'
      ),
      (
        '4. Sin garantía de atención',
        'Registrar una solicitud no garantiza que se otorgue atención médica, '
            'traslado o financiamiento. Cada caso se evalúa según los criterios de '
            'la organización y de las instituciones aliadas.'
      ),
      (
        '5. No es un servicio de emergencias',
        'CONTIGO no sustituye la consulta médica ni los servicios de emergencia. '
            'Ante una urgencia, acude al centro de salud más cercano.'
      ),
      (
        '6. Cambios',
        'Estos términos pueden cambiar. Te pediremos aceptar la nueva versión '
            'cuando sea necesario.'
      ),
    ],
  );

  static const _privacyEs = LegalDemoDocument(
    title: 'Política de privacidad (demostración)',
    sections: [
      (
        'Aviso',
        'Este documento es una versión de demostración para el MVP de CONTIGO. '
            'No tiene validez legal y será reemplazado por el aviso de privacidad '
            'oficial aprobado por la organización antes del lanzamiento.'
      ),
      (
        '1. Datos que recopilamos',
        'Datos de contacto del responsable (nombre, teléfono, correo), datos de '
            'las niñas y niños registrados, información médica del expediente y '
            'los documentos que subas.'
      ),
      (
        '2. Para qué los usamos',
        'Para preparar y dar seguimiento a las solicitudes de atención, '
            'comunicarnos contigo y compartir el expediente con los profesionales e '
            'instituciones que participan en el caso.'
      ),
      (
        '3. Con quién los compartimos',
        'Solo con el personal autorizado de CONTIGO y con las instituciones de '
            'salud involucradas en el caso, y únicamente cuando hayas dado los '
            'consentimientos correspondientes.'
      ),
      (
        '4. Seguridad',
        'Protegemos la información con acceso por roles, conexiones cifradas y '
            'registro de actividad.'
      ),
      (
        '5. Tus derechos',
        'Puedes consultar, corregir o pedir la eliminación de tus datos y '
            'retirar tus consentimientos escribiendo al equipo de CONTIGO.'
      ),
    ],
  );

  static const _termsEn = LegalDemoDocument(
    title: 'Terms and conditions (demo)',
    sections: [
      (
        'Notice',
        'This is a demo version for the CONTIGO MVP. It has no legal validity and '
            'will be replaced by the official terms approved by the organization '
            'before launch.'
      ),
      (
        '1. Purpose of the service',
        'CONTIGO helps families gather the medical information and documents '
            'needed to request care for children. The platform coordinates the '
            'work of families, volunteers, coordinators and health professionals.'
      ),
      (
        '2. User account',
        'You must provide truthful information and keep your password secret. '
            'You are responsible for activity on your account. You may request to '
            'close it at any time.'
      ),
      (
        '3. Permitted use',
        'Use CONTIGO only to manage real care requests for children under your '
            'legal responsibility. Do not upload third-party information without '
            'authorization or false content.'
      ),
      (
        '4. No guarantee of care',
        'Submitting a request does not guarantee medical care, transfer or '
            'funding. Each case is evaluated according to the criteria of the '
            'organization and its partner institutions.'
      ),
      (
        '5. Not an emergency service',
        'CONTIGO does not replace medical consultation or emergency services. In '
            'an emergency, go to the nearest health center.'
      ),
      (
        '6. Changes',
        'These terms may change. We will ask you to accept the new version when '
            'necessary.'
      ),
    ],
  );

  static const _privacyEn = LegalDemoDocument(
    title: 'Privacy policy (demo)',
    sections: [
      (
        'Notice',
        'This is a demo version for the CONTIGO MVP. It has no legal validity and '
            'will be replaced by the official privacy notice approved by the '
            'organization before launch.'
      ),
      (
        '1. Data we collect',
        'Contact details of the guardian (name, phone, email), data of the '
            'registered children, medical information in the case file and the '
            'documents you upload.'
      ),
      (
        '2. How we use it',
        'To prepare and follow up on care requests, communicate with you and '
            'share the case file with the professionals and institutions involved '
            'in the case.'
      ),
      (
        '3. Who we share it with',
        'Only with authorized CONTIGO staff and the health institutions involved '
            'in the case, and only when you have given the corresponding consents.'
      ),
      (
        '4. Security',
        'We protect information with role-based access, encrypted connections and '
            'activity logging.'
      ),
      (
        '5. Your rights',
        'You can review, correct or request deletion of your data and withdraw '
            'your consents by writing to the CONTIGO team.'
      ),
    ],
  );
}
