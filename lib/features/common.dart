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
    final colors = [
      Colors.teal, Colors.indigo, Colors.orange, Colors.pink,
      Colors.green, Colors.blue, Colors.deepPurple, Colors.brown,
    ];
    final c = colors[name.codeUnits.fold<int>(0, (a, b) => a + b) % colors.length];
    return CircleAvatar(
      radius: radius,
      backgroundColor: c,
      child: Text(initials(name),
          style: TextStyle(color: Colors.white, fontSize: radius * 0.8, fontWeight: FontWeight.w600)),
    );
  }
}

class RoleChip extends StatelessWidget {
  const RoleChip(this.role, {super.key});
  final Role role;

  @override
  Widget build(BuildContext context) {
    final color = switch (role) {
      Role.admin => Colors.red,
      Role.delivery => Colors.blue,
      Role.shipping => Colors.orange,
      Role.staff => Colors.grey,
    };
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.25 : 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(role.label, style: TextStyle(color: dark ? color.shade200 : color.shade800, fontSize: 12)),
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
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(text),
    backgroundColor: error ? Theme.of(context).colorScheme.error : null,
  ));
}

/// Inauliza kamera au gallery (kwenye web: gallery tu) na kurudisha picha.
Future<XFile?> pickImage(BuildContext context) async {
  final picker = ImagePicker();
  ImageSource? source = ImageSource.gallery;
  if (!kIsWeb) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(children: [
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
        ]),
      ),
    );
  }
  if (source == null) return null;
  return picker.pickImage(source: source, imageQuality: 75, maxWidth: 1800);
}
