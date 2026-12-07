import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';

class FamilyPatientPortrait extends StatefulWidget {
  final Session session;
  final String? photoId;
  const FamilyPatientPortrait({super.key, required this.session, this.photoId});
  @override
  State<FamilyPatientPortrait> createState() => FamilyPatientPortraitState();
}

class FamilyPatientPortraitState extends State<FamilyPatientPortrait> {
  Future<String?>? photoUrl;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant FamilyPatientPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoId != widget.photoId) _load();
  }

  void _load() {
    final id = widget.photoId;
    if (id == null || id.isEmpty) {
      photoUrl = Future<String?>.value(null);
    } else {
      photoUrl = widget.session.api
          .get('/archivos/$id/url')
          .then((v) => v is Map ? v['url']?.toString() : null)
          .catchError((Object _) => null);
    }
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
            width: 65,
            height: 66,
            child: FutureBuilder<String?>(
                future: photoUrl,
                builder: (context, snap) {
                  final url = snap.data;
                  if (url == null || url.isEmpty) {
                    return const ColoredBox(
                        color: ContigoColors.azul,
                        child: Icon(Icons.child_care_rounded,
                            size: 34, color: ContigoColors.vino));
                  }
                  return Image.network(url,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(
                              color: ContigoColors.azul,
                              child: Icon(Icons.child_care_rounded,
                                  color: ContigoColors.vino)));
                })),
      );
}
