import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../core/format.dart';
import '../core/supa.dart';
import '../models/profile.dart';

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.radius = 18});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // Minimalist: herufi za kwanza kwenye duara hafifu, bila rangi nyingi.
    final scheme = Theme.of(context).colorScheme;
    // Duara la karatasi lenye mpaka wa wino na herufi za serif.
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        shape: BoxShape.circle,
        border: Border.all(color: scheme.onSurface, width: 1.2),
      ),
      child: Text(
        initials(name),
        style: TextStyle(
          fontFamily: 'Fraunces',
          color: scheme.onSurface,
          fontSize: radius * 0.75,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class RoleChip extends StatelessWidget {
  const RoleChip(this.role, {super.key});
  final Role role;

  @override
  Widget build(BuildContext context) {
    // Minimalist: neno tu, bila kijaza; admin anaonekana kwa uzito wa herufi.
    final scheme = Theme.of(context).colorScheme;
    return Text(
      role.label,
      style: TextStyle(
        color: role == Role.admin ? scheme.onSurface : scheme.onSurfaceVariant,
        fontSize: 12.5,
        fontWeight: role == Role.admin ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView(this.error, {super.key});
  final Object error;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text('Hitilafu: ${friendlyError(error)}', textAlign: TextAlign.center),
    ),
  );
}

void showSnack(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(text), backgroundColor: error ? Theme.of(context).colorScheme.error : null));
}

/// Inauliza kamera au gallery (kwenye web: gallery tu) na kurudisha picha.
Future<XFile?> pickImage(BuildContext context) async {
  final picker = ImagePicker();
  ImageSource? source = ImageSource.gallery;
  if (!kIsWeb) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Piga picha'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Chagua kwenye gallery'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }
  if (source == null) return null;
  return picker.pickImage(source: source, imageQuality: 75, maxWidth: 1800);
}
