import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/followup_labels.dart' show familyPhoneLabel;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../access/access_screen.dart' show ContigoWaveHeader, ContigoBottomWave;
import '../seguimiento/family_followup.dart' show FamilyNotificationsPage;

class ProfilePage extends StatefulWidget {
  final Session session;
  const ProfilePage({super.key, required this.session});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<dynamic> _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _profile = widget.session.api.get('/me');
    if (mounted) setState(() {});
  }

  Future<void> _edit(Map<String, dynamic> profile) async {
    final names = TextEditingController(text: '${profile['nombres'] ?? ''}');
    final last = TextEditingController(text: '${profile['apellidos'] ?? ''}');
    final phone = TextEditingController(text: '${profile['telefono'] ?? ''}');
    String language = profile['idioma'] == 'en' ? 'en' : 'es';
    final key = GlobalKey<FormState>();
    bool saving = false;
    await showDialogDisposing<void>(
          context: context,
          controllers: [names, last, phone],
          builder: (dialogContext) => StatefulBuilder(
              builder: (ctx, update) => AlertDialog(
                    title: const ContigoText('Editar perfil'),
                    content: SingleChildScrollView(
                        child: Form(
                            key: key,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextFormField(
                                    controller: names,
                                    decoration: fieldDecoration('Nombres'),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                            ? ContigoLanguage.translate('Obligatorio')
                                            : null),
                                const SizedBox(height: 10),
                                TextFormField(
                                    controller: last,
                                    decoration: fieldDecoration('Apellidos'),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                            ? ContigoLanguage.translate('Obligatorio')
                                            : null),
                                const SizedBox(height: 10),
                                TextFormField(
                                    controller: phone,
                                    keyboardType: TextInputType.phone,
                                    decoration:
                                        fieldDecoration('Teléfono (+504)'),
                                    validator: (v) => RegExp(r'^(\+504)?\d{8}$')
                                            .hasMatch((v ?? '').replaceAll(
                                                RegExp(r'[\s-]'), ''))
                                        ? null
                                        : ContigoLanguage.translate(
                                            'Número hondureño inválido')),
                                const SizedBox(height: 10),
                                DropdownButtonFormField<String>(
                                    initialValue: language,
                                    decoration: fieldDecoration(
                                        'Idioma de preferencia'),
                                    items: const [
                                      DropdownMenuItem(
                                          value: 'es',
                                          child: ContigoText('Español')),
                                      DropdownMenuItem(
                                          value: 'en',
                                          child: ContigoText('English')),
                                    ],
                                    onChanged: saving
                                        ? null
                                        : (v) => update(
                                            () => language = v ?? language)),
                              ],
                            ))),
                    actions: [
                      TextButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(dialogContext),
                          child: const ContigoText('Cancelar')),
                      FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  if (!key.currentState!.validate()) return;
                                  update(() => saving = true);
                                  try {
                                    await widget.session.api.patch('/me', {
                                      'nombres': names.text.trim(),
                                      'apellidos': last.text.trim(),
                                      'telefono': phone.text.trim(),
                                      'idioma': language,
                                    });
                                    await ContigoLanguage.set(language);
                                    if (!dialogContext.mounted) return;
                                    Navigator.pop(dialogContext);
                                    if (mounted) {
                                      _reload();
                                      showMessage(
                                          context, 'Perfil actualizado');
                                    }
                                  } catch (e) {
                                    if (dialogContext.mounted) {
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(SnackBar(
                                              content: ContigoText('$e')));
                                      update(() => saving = false);
                                    }
                                  }
                                },
                          child: const ContigoText('Guardar')),
                    ],
                  )));
  }

  Future<void> _verifyEmail() async {
    final token = TextEditingController();
    await showDialogDisposing<void>(
          context: context,
          controllers: [token],
          builder: (dialogContext) => AlertDialog(
                title: const ContigoText('Verificar correo'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  const ContigoText(
                      'Introduce el código recibido en tu correo electrónico.'),
                  TextField(
                      controller: token,
                      decoration: fieldDecoration('Código de verificación')),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const ContigoText('Cancelar')),
                  TextButton(
                      onPressed: () async {
                        try {
                          await widget.session.api
                              .post('/auth/correo/reenviar', {});
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                                const SnackBar(
                                    content: ContigoText(
                                        'Solicitud de reenvío registrada. Revisa tu correo.')));
                          }
                        } catch (e) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(content: ContigoText('$e')));
                          }
                        }
                      },
                      child: const ContigoText('Reenviar')),
                  FilledButton(
                      onPressed: () async {
                        if (token.text.trim().isEmpty) return;
                        try {
                          await widget.session.api.post(
                              '/auth/correo/verificar',
                              {'token': token.text.trim()});
                          if (!dialogContext.mounted) return;
                          Navigator.pop(dialogContext);
                          if (mounted) {
                            _reload();
                            showMessage(
                                context, 'Correo verificado correctamente');
                          }
                        } catch (e) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(content: ContigoText('$e')));
                          }
                        }
                      },
                      child: const ContigoText('Verificar')),
                ],
              ));
  }

  Future<void> _preferences() async {
    try {
      final response = await widget.session.api.get('/me/preferencias');
      if (!mounted) return;
      final root = response is Map
          ? Map<String, dynamic>.from(response)
          : <String, dynamic>{};
      final original = root['push'] is Map
          ? Map<String, dynamic>.from(root['push'] as Map)
          : <String, dynamic>{};
      final values = <String, bool>{
        for (final category in const [
          'mensajes',
          'correcciones',
          'estados',
          'documentos',
          'citas'
        ])
          category: original[category] == true,
      };
      bool saving = false;
      await showDialog<void>(
          context: context,
          builder: (dialogContext) => StatefulBuilder(
              builder: (ctx, update) => AlertDialog(
                    title: const ContigoText('Notificaciones push'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      const ContigoText(
                          'La bandeja de notificaciones permanece disponible aunque desactives los avisos push.'),
                      for (final entry in values.entries)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: ContigoText(entry.key[0].toUpperCase() +
                              entry.key.substring(1)),
                          value: entry.value,
                          onChanged: saving
                              ? null
                              : (v) => update(() => values[entry.key] = v),
                        ),
                    ])),
                    actions: [
                      TextButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(dialogContext),
                          child: const ContigoText('Cancelar')),
                      FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  update(() => saving = true);
                                  try {
                                    await widget.session.api.put(
                                        '/me/preferencias', {'push': values});
                                    if (!dialogContext.mounted) return;
                                    Navigator.pop(dialogContext);
                                    if (mounted) {
                                      showMessage(
                                          context, 'Preferencias guardadas');
                                    }
                                  } catch (e) {
                                    if (dialogContext.mounted) {
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(SnackBar(
                                              content: ContigoText('$e')));
                                      update(() => saving = false);
                                    }
                                  }
                                },
                          child: const ContigoText('Guardar')),
                    ],
                  )));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _passwordDialog() async {
    final current = TextEditingController();
    final next = TextEditingController();
    await showDialogDisposing<void>(
          context: context,
          controllers: [current, next],
          builder: (dialogContext) => AlertDialog(
                title: const ContigoText('Cambiar contraseña'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: current,
                      obscureText: true,
                      decoration: fieldDecoration('Contraseña actual')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: next,
                      obscureText: true,
                      decoration: fieldDecoration(
                          'Nueva contraseña (10 o más caracteres)')),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const ContigoText('Cancelar')),
                  FilledButton(
                      onPressed: () async {
                        try {
                          if (next.text.length < 10 || next.text.length > 128) {
                            throw Exception(
                                'La contraseña debe tener entre 10 y 128 caracteres');
                          }
                          await widget.session.api.patch('/me/password', {
                            'actual': current.text,
                            'nueva': next.text,
                          });
                          if (!dialogContext.mounted) return;
                          Navigator.pop(dialogContext);
                          if (mounted) {
                            showMessage(context, 'Contraseña actualizada');
                          }
                        } catch (e) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(content: ContigoText('$e')));
                          }
                        }
                      },
                      child: const ContigoText('Guardar')),
                ],
              ));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          const ContigoWaveHeader(title: 'Perfil y configuración'),
          Expanded(
              child: Stack(children: [
            const Positioned.fill(
                child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ContigoBottomWave())),
            FutureBuilder<dynamic>(
                future: _profile,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          ErrorNotice(snapshot.error.toString()),
                          FilledButton(
                              onPressed: _reload,
                              child: const ContigoText('Reintentar')),
                        ]);
                  }
                  final user = Map<String, dynamic>.from(snapshot.data as Map);
                  return RefreshIndicator(
                    onRefresh: () async {
                      _reload();
                      await _profile;
                    },
                    child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(15, 14, 15, 80),
                        children: [
                          Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(17),
                            child: InkWell(
                              onTap: () => _edit(user),
                              borderRadius: BorderRadius.circular(17),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: ContigoColors.amarillo,
                                  borderRadius: BorderRadius.circular(17),
                                ),
                                child: Row(children: [
                                  Container(
                                      width: 72,
                                      height: 72,
                                      decoration: const BoxDecoration(
                                          color: ContigoColors.rosa,
                                          shape: BoxShape.circle),
                                      child: const Icon(Icons.person_rounded,
                                          size: 52, color: ContigoColors.vino)),
                                  const SizedBox(width: 13),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        ContigoText(
                                            '${user['nombres'] ?? ''} ${user['apellidos'] ?? ''}',
                                            style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800)),
                                        const SizedBox(height: 5),
                                        Row(children: [
                                          const Icon(Icons.mail_rounded,
                                              size: 14,
                                              color: ContigoColors.vino),
                                          const SizedBox(width: 5),
                                          Expanded(
                                              child: ContigoText(
                                                  '${user['correo'] ?? ''}',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 11))),
                                        ]),
                                        const SizedBox(height: 4),
                                        Row(children: [
                                          const Icon(Icons.phone_rounded,
                                              size: 14,
                                              color: ContigoColors.vino),
                                          const SizedBox(width: 5),
                                          ContigoText(
                                              familyPhoneLabel(user['telefono']),
                                              style: const TextStyle(
                                                  fontSize: 12)),
                                        ]),
                                      ])),
                                ]),
                              ),
                            ),
                          ),
                          const SizedBox(height: 19),
                          _profileOption('Idioma', Icons.language_rounded,
                              ContigoColors.azul, () => _edit(user)),
                          _profileOption(
                              'Notificaciones',
                              Icons.notifications_outlined,
                              ContigoColors.amarillo,
                              () => Navigator.push<void>(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => FamilyNotificationsPage(
                                          session: widget.session, caseCode: '')))),
                          _profileOption(
                              'Preferencias de avisos',
                              Icons.tune_outlined,
                              ContigoColors.azul,
                              _preferences),
                          _profileOption(
                              'Cambiar contraseña',
                              Icons.lock_outline,
                              ContigoColors.lila,
                              _passwordDialog),
                          if (user['correoVerificado'] != true)
                            _profileOption(
                                'Verificar correo',
                                Icons.mark_email_unread_outlined,
                                ContigoColors.rosa,
                                _verifyEmail),
                          _profileOption('Cerrar sesión', Icons.logout_rounded,
                              const Color(0xFFFFE8E7), () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const ContigoText('¿Cerrar sesión?'),
                                content: const ContigoText(
                                    'Tendrás que volver a iniciar sesión para consultar tus solicitudes.'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: const ContigoText('Cancelar')),
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      child:
                                          const ContigoText('Cerrar sesión')),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                            await widget.session.signOut();
                            if (context.mounted) Navigator.maybePop(context);
                          }, logout: true),
                          if (_error != null) ErrorNotice(_error!),
                        ]),
                  );
                }),
          ])),
        ]),
      ));

  Widget _profileOption(
          String title, IconData icon, Color color, VoidCallback onTap,
          {bool logout = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFE7E2E2))),
              child: Row(children: [
                Container(
                    width: 46,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: color, borderRadius: BorderRadius.circular(11)),
                    child: Icon(icon,
                        size: 24,
                        color: logout
                            ? const Color(0xFFC02533)
                            : ContigoColors.vinoOscuro)),
                const SizedBox(width: 13),
                Expanded(
                    child: ContigoText(title,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color:
                                logout ? ContigoColors.vino : Colors.black87))),
                const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFF55515A)),
              ]),
            ),
          ),
        ),
      );
}
