import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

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
    // Duara tulivu lenye herufi za kwanza.
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, shape: BoxShape.circle),
      child: Text(
        initials(name),
        style: TextStyle(
          fontFamily: 'Inter',
          color: scheme.onSurface,
          fontSize: radius * 0.72,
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
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    // iPhone: action sheet ya Apple kutoka chini.
    source = await showCupertinoModalPopup<ImageSource>(
      context: context,
      builder: (c) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(c, ImageSource.camera),
            child: const Text('Piga picha'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(c, ImageSource.gallery),
            child: const Text('Chagua kwenye Picha'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(c),
          child: const Text('Ghairi'),
        ),
      ),
    );
  } else if (!kIsWeb) {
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
