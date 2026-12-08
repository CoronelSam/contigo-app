import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'traducciones/admin_configuracion_en.dart';
import 'traducciones/coordinador_acciones_en.dart';
import 'traducciones/familia_en.dart';
import 'traducciones/honduras_en.dart';
import 'traducciones/medico_admin_en.dart';
import 'traducciones/push_en.dart';
import 'traducciones/seguimiento_documentos_en.dart';
import 'traducciones/voluntario_coordinador_en.dart';

/// Idioma elegido en CONTIGO. Se comparte entre rutas y se recupera al abrir la app.
/// Nunca modifica el idioma de un usuario remoto sin confirmar PATCH /me.
class ContigoLanguage {
  ContigoLanguage._();
  static final ValueNotifier<String> current = ValueNotifier<String>('es');

  /// Si la persona ya eligió idioma en este dispositivo. Tras cerrar sesión
  /// no se vuelve a preguntar; se puede cambiar volviendo desde el login.
  static bool chosen = false;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    chosen = prefs.containsKey('idioma');
    current.value = prefs.getString('idioma') == 'en' ? 'en' : 'es';
  }

  static Future<void> set(String value) async {
    final normalized = value == 'en' ? 'en' : 'es';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('idioma', normalized);
    chosen = true;
    current.value = normalized;
  }

  static String translate(String spanish) {
    if (current.value != 'en') return spanish;
    final exact = english[spanish] ?? _porArea[spanish];
    if (exact != null) return exact;
    if (spanish.startsWith('¡Hola, ')) {
      return 'Hello, ${spanish.substring('¡Hola, '.length)}';
    }
    if (spanish.startsWith('Página ')) {
      return 'Page ${spanish.substring('Página '.length)}';
    }
    if (spanish.startsWith('Expediente: ')) {
      return 'Case: ${spanish.substring('Expediente: '.length)}';
    }
    if (spanish.startsWith('Mis niños: ')) {
      return spanish
          .replaceFirst('Mis niños:', 'My children:')
          .replaceFirst('Solicitudes abiertas:', 'Open requests:');
    }
    if (spanish.startsWith('Niño seleccionado: ')) {
      return 'Selected child: ${spanish.substring('Niño seleccionado: '.length)}';
    }
    if (spanish.startsWith('Nacimiento: ')) {
      return 'Date of birth: ${spanish.substring('Nacimiento: '.length)}';
    }
    if (spanish.startsWith('Solicitud ') && spanish.length > 10) {
      return 'Request ${spanish.substring('Solicitud '.length)}';
    }
    if (spanish.startsWith('Tu expediente está en estado ')) {
      final prefix = 'Tu expediente está en estado ';
      return 'Your case is in status ${spanish.substring(prefix.length)}';
    }
    return spanish;
  }

  /// Si el texto exacto tiene inglés en algún diccionario. Lo usan las pruebas
  /// para detectar textos que se quedarían en español.
  static bool hasEnglish(String spanish) =>
      english.containsKey(spanish) || _porArea.containsKey(spanish);

  /// Traducciones de cada área, en `traducciones/`. `english` tiene prioridad.
  static final Map<String, String> _porArea = {
    ...familiaEnglish,
    ...coordinadorAccionesEnglish,
    ...hondurasEnglish,
    ...adminConfiguracionEnglish,
    ...pushEnglish,
    ...seguimientoDocumentosEnglish,
    ...voluntarioCoordinadorEnglish,
    ...medicoAdminEnglish,
  };

  static const Map<String, String> english = {
    'Comenzar': 'Get started',
    'Activar cuenta': 'Activate account',
    'Confirmo que este tutor también es responsable legal del niño o niña.': 'I confirm that this guardian is also a legal guardian of the child.',
    'Verificando tu correo...': 'Verifying your email...',
    'No se pudo verificar tu correo.': 'Could not verify your email address.',
    'Crea la contraseña para activar tu cuenta de personal.': 'Create a password to activate your staff account.',
    'Cuenta activada. Inicia sesión.': 'Account activated. Please sign in.',
    'Abre los dos documentos para habilitar la aceptación.': 'Open both documents to enable acceptance.',
    'No se pudo abrir el documento legal. Intenta nuevamente.': 'Could not open the legal document. Please try again.',
    'Selecciona tu\nidioma': 'Choose your\nlanguage',
    'Selecciona tu idioma': 'Choose your language',
    'Continuar': 'Continue',
    'Volver': 'Back',
    'Iniciar sesión': 'Sign in',
    'Crear cuenta': 'Create account',
    'Recuperar contraseña': 'Recover password',
    'Nueva contraseña': 'New password',
    'Olvidé mi contraseña': 'Forgot my password',
    'Correo electrónico': 'Email address',
    'Contraseña': 'Password',
    'Contraseña nueva': 'New password',
    'Contraseña actualizada. Inicia sesión.':
        'Password updated. Please sign in.',
    'Mostrar contraseña': 'Show password',
    'Ocultar contraseña': 'Hide password',
    'Nombres': 'First names',
    'Apellidos': 'Last names',
    'Nombres *': 'First names *',
    'Apellidos *': 'Last names *',
    'Teléfono (+504)': 'Phone (+504)',
    'Teléfono (+504) *': 'Phone (+504) *',
    'Confirmar contraseña': 'Confirm password',
    'Acepto términos y privacidad': 'I accept the terms and privacy policy',
    'Términos y condiciones': 'Terms and conditions',
    'Política de privacidad': 'Privacy policy',
    'Ya tengo una cuenta': 'I already have an account',
    'Ingresa tu correo electrónico y te enviaremos un enlace para restablecer tu contraseña.':
        'Enter your email address and we will send a password reset link.',
    'Solicitar recuperación': 'Request password reset',
    'Ya tengo el enlace o token de recuperación':
        'I already have the recovery link or token',
    'Ingresa el token recibido por correo y crea una contraseña nueva.':
        'Enter the token sent to your email and create a new password.',
    'Token de recuperación': 'Recovery token',
    'Cambiar contraseña': 'Change password',
    'Campo obligatorio': 'Required field',
    'Correo electrónico inválido': 'Invalid email address',
    'Las contraseñas no coinciden': 'Passwords do not match',
    'La contraseña debe tener entre 10 y 128 caracteres':
        'Your password must contain 10 to 128 characters',
    'Ingresa un teléfono hondureño válido':
        'Enter a valid Honduran phone number',
    'Digitalización y gestión de solicitudes para niños en Honduras.':
        'Digital applications and case management for children in Honduras.',
    'Inicio': 'Home',
    'Inicio familiar': 'Family home',
    'Nueva\nsolicitud': 'New\nrequest',
    'Nueva solicitud': 'New request',
    'Nueva solicitud de atención': 'New care request',
    'Mis niños': 'My children',
    'Mis niños:': 'My children:',
    'Documentos': 'Documents',
    'Seguimiento': 'Case tracking',
    'Mi perfil': 'My profile',
    'Preferencias de avisos': 'Notification preferences',
    'Teléfono *': 'Phone *',
    'Dirección (opcional)': 'Address (optional)',
    'Faltan documentos': 'Documents needed',
    'Expediente completo': 'Case file complete',
    'Preparando documentación': 'Preparing documents',
    'En evaluación': 'Under evaluation',
    'Derivada en Honduras': 'Referred in Honduras',
    'Atendida en Honduras': 'Treated in Honduras',
    'Estado no disponible': 'Status unavailable',

    'Ayuda y recursos': 'Help and resources',
    'Guía pendiente de publicación.': 'Guide pending publication.',
    'Los contactos oficiales de apoyo están pendientes de publicación.':
        'Official support contacts are pending publication.',
    'Reintentar': 'Try again',
    'No se pudo restaurar la sesión segura. Verifica el almacenamiento del dispositivo e inténtalo de nuevo.':
        'Could not restore the secure session. Check the device storage settings and try again.',
    'Configura los documentos legales oficiales para habilitar el registro.':
        'Configure the official legal documents to enable registration.',
    'Documentos de demostración: no son los términos oficiales.':
        'Demo documents: these are not the official terms.',
    'No se pudo actualizar el resumen.': 'Could not update the summary.',
    'No se pudieron cargar tus solicitudes.': 'Could not load your requests.',
    'Todavía no tienes solicitudes con documentos. Crea una solicitud desde Inicio.':
        'You have no requests with documents yet. Create a request from Home.',
    'Selecciona el expediente': 'Select a case',
    'Selecciona el niño para crear una solicitud':
        'Select a child to create a request',
    'Aún no hay niños registrados. Registra uno para continuar.':
        'No children registered yet. Register a child to continue.',
    'Inicia una solicitud de atención para el niño seleccionado. Te guiaremos paso a paso para completar la información y los documentos necesarios.':
        'Start a care request for the selected child. We will guide you step by step through the required information and documents.',
    'Registrar otro niño': 'Register another child',
    'Registrar niño': 'Register child',
    'Registrar responsable legal': 'Register legal guardian',
    'Mis niños registrados': 'My registered children',
    'Iniciar una solicitud': 'Start a request',
    'Actualizar': 'Refresh',
    'Sin documentos': 'No documents',
    'Sin conexión': 'No connection',
    'Volver a intentar': 'Try again',
    'Ver detalles': 'View details',
    'Fecha de nacimiento': 'Date of birth',
    'Dirección': 'Address',
    'Sin datos': 'No data',
    'Niño seleccionado': 'Selected child',
    'Crear solicitud': 'Create request',
    'Anterior': 'Previous',
    'Siguiente': 'Next',
    'Apellido paterno *': 'Paternal surname *',
    'Apellido materno *': 'Maternal surname *',
    'Fecha de nacimiento *': 'Date of birth *',
    'Sexo *': 'Sex *',
    'Femenino': 'Female',
    'Masculino': 'Male',
    'Departamento *': 'Department *',
    'Municipio *': 'Municipality *',
    'Dirección *': 'Address *',
    'Posible registro duplicado': 'Possible duplicate record',
    'Cancelar': 'Cancel',
    'Es otro niño': 'This is another child',
    'Agregar otro padre o tutor': 'Add another parent or guardian',
    'Datos del tutor adicional': 'Additional guardian information',
    'Parentesco *': 'Relationship *',
    'Confirmo que soy responsable legal del niño o niña.':
        'I confirm that I am the child’s legal guardian.',
    'Al guardar este responsable, podrás registrar el otro tutor.':
        'After saving this guardian, you can register another guardian.',
    'Guardar y continuar': 'Save and continue',
    'Guardar tutor y continuar': 'Save guardian and continue',
    'Omitir tutor adicional': 'Skip additional guardian',
    'Elegir modalidad': 'Choose submission method',
    '¿Cómo deseas completar tu solicitud?':
        'How would you like to complete your request?',
    'Llenar en la aplicación': 'Fill it out in the app',
    'Fotografiar formularios llenos': 'Photograph completed forms',
    'Puedes responder las preguntas paso a paso.':
        'You can answer the questions step by step.',
    'Puedes capturar formularios escritos a mano para extraer la información.':
        'You can photograph handwritten forms to extract the information.',
    'Puedes guardar tu avance y continuar después.':
        'You can save your progress and continue later.',
    'Consultar formulario médico': 'View medical form',
    'Consultar documentos': 'View documents',
    'Editar perfil': 'Edit profile',
    'Idioma': 'Language',
    'Idioma de preferencia': 'Preferred language',
    'Notificaciones push': 'Push notifications',
    'Guardar': 'Save',
    'Perfil actualizado': 'Profile updated',
    'Verificar correo': 'Verify email',
    'Reenviar': 'Resend',
    'Cerrar sesión': 'Sign out',
    'Obligatorio': 'Required',
    'Número hondureño inválido': 'Invalid Honduran number',
    'Datos de perfil': 'Profile details',
    'Sin solicitud': 'No request',
    'Niño registrado': 'Registered child',
    'Revisa antes de crear otro registro.':
        'Review the information before creating another record.',
    'Ya hay un niño con datos similares. Revisa antes de crear otro registro.':
        'A child with similar information is already registered. Review the details before creating another record.',
    'Selecciona el parentesco y confirma tu responsabilidad legal.':
        'Choose the relationship and confirm that you are the legal guardian.',
    'Selecciona el parentesco.': 'Choose a relationship.',
    'Correo electrónico *': 'Email address *',
    'Código de verificación': 'Verification code',
    'Introduce el código recibido en tu correo electrónico.':
        'Enter the code sent to your email address.',
    'Solicitud de reenvío registrada. Revisa tu correo.':
        'Resend requested. Please check your email.',
    'Correo verificado correctamente': 'Email successfully verified',
    'La bandeja de notificaciones permanece disponible aunque desactives los avisos push.':
        'Your notification inbox remains available even if you turn off push alerts.',
    'Preferencias guardadas': 'Preferences saved',
    'Nueva contraseña (10 o más caracteres)':
        'New password (10 or more characters)',
    'Perfil y configuración': 'Profile and settings',
    'Editar mis datos': 'Edit my information',
    'Token inválido': 'Invalid token',
    'Si la cuenta existe, recibirás instrucciones por correo.':
        'If the account exists, you will receive instructions by email.',
    'Debes abrir y aceptar los documentos legales oficiales vigentes.':
        'You must open and accept the current official legal documents.',
    'Ingresa ocho dígitos (opcional +504)':
        'Enter eight digits (optional +504)',
    'Correo inválido': 'Invalid email address',
    'Teléfono inválido': 'Invalid phone number',
    'Documento': 'Document',
    'Seleccionar': 'Select',
    'Solicitudes abiertas:': 'Open requests:',
    'Sin resultados': 'No results',
    'Revisa tu conexión': 'Check your connection',
    'Solicitud en revisión': 'Request under review',
    'Borrador': 'Draft',
    'Documentos pendientes': 'Documents pending',
    'En revisión': 'Under review',
    'No se pudieron cargar los departamentos.': 'Could not load departments.',
    'No se pudieron cargar los municipios.': 'Could not load municipalities.',
    'No se pudieron cargar los parentescos.': 'Could not load relationships.',
    'Selecciona fecha de nacimiento, departamento y municipio.':
        'Select a date of birth, department, and municipality.',
    'Ingresa un teléfono válido': 'Enter a valid phone number',
    'Verificar': 'Verify',
    'Español': 'Spanish',
    'English': 'English',
    'Contraseña actualizada': 'Password updated',
    'Versión:': 'Version:',
  };
}

/// Textos estáticos y dinámicos del recorrido 01–12 que reaccionan al cambio
/// de idioma aun cuando la pantalla permanece montada.
class ContigoText extends StatelessWidget {
  const ContigoText(this.data,
      {super.key,
      this.style,
      this.textAlign,
      this.maxLines,
      this.overflow,
      this.softWrap,
      this.textDirection,
      this.textScaler,
      this.semanticsLabel,
      this.strutStyle,
      this.locale,
      this.selectionColor,
      this.textWidthBasis,
      this.textHeightBehavior});
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextDirection? textDirection;
  final TextScaler? textScaler;
  final String? semanticsLabel;
  final StrutStyle? strutStyle;
  final Locale? locale;
  final Color? selectionColor;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: ContigoLanguage.current,
        builder: (context, _, child) => Text(
          ContigoLanguage.translate(data),
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          softWrap: softWrap,
          textDirection: textDirection,
          textScaler: textScaler,
          semanticsLabel: semanticsLabel,
          strutStyle: strutStyle,
          locale: locale,
          selectionColor: selectionColor,
          textWidthBasis: textWidthBasis,
          textHeightBehavior: textHeightBehavior,
        ),
      );
}
