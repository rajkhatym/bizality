import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../core/ux.dart';
import '../../data/providers.dart';

/// Picha kutoka bucket binafsi (inapata link ya muda), bofya kuona kubwa.
///
/// Wakati picha inapakia, inaonyesha [thumb] (picha ndogo ya 24px iliyohifadhiwa
/// kwenye database) ikiwa na blur, kwa ukubwa na umbo halisi la picha, kisha
/// picha kamili inaingia kwa fade. Hakuna kuruka kwa mpangilio (layout shift).
class AttachmentImage extends ConsumerWidget {
  const AttachmentImage({
    super.key,
    required this.bucket,
    required this.path,
    this.thumb,
    this.maxHeight = 240,
    this.maxWidth = 360,
  });

  final String bucket;

  /// null = picha bado inapakiwa na mtumiaji huyu (ujumbe wa optimistic).
  final String? path;
  final String? thumb;
  final double maxHeight;
  final double maxWidth;

  static final _decoded = <String, (Uint8List, double)>{};

  static (Uint8List, double)? _thumb(String? b64) {
    if (b64 == null || b64.isEmpty) return null;
    return _decoded.putIfAbsent(b64, () {
      final bytes = base64Decode(b64);
      final im = img.decodeImage(bytes);
      final aspect = im == null || im.height == 0 ? 4 / 3 : im.width / im.height;
      return (bytes, aspect);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      LayoutBuilder(builder: (context, c) => _build(context, ref, c.maxWidth.isFinite ? c.maxWidth : maxWidth));

  Widget _build(BuildContext context, WidgetRef ref, double available) {
    final t = _thumb(thumb);
    final aspect = t?.$2 ?? 4 / 3;
    var w = available < maxWidth ? available : maxWidth;
    var h = w / aspect;
    if (h > maxHeight) {
      h = maxHeight;
      w = h * aspect;
    }

    final placeholder = t == null
        ? Skeleton(
            child: Bone(width: w, height: h, radius: 0),
          )
        : ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8, tileMode: TileMode.decal),
            child: Image.memory(t.$1, width: w, height: h, fit: BoxFit.cover, gaplessPlayback: true),
          );

    Widget content;
    if (path == null) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          placeholder,
          const Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
            ),
          ),
        ],
      );
    } else {
      final url = ref.watch(signedUrlProvider((bucket: bucket, path: path!)));
      content = Stack(
        fit: StackFit.expand,
        children: [
          placeholder,
          if (url.value case final u?)
            GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (c) => Dialog(child: InteractiveViewer(child: Image.network(u))),
              ),
              child: Image.network(
                u,
                fit: BoxFit.cover,
                frameBuilder: (_, child, frame, sync) => sync
                    ? child
                    : AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                        child: child,
                      ),
                errorBuilder: (_, _, _) => const Center(child: Text('Picha haipatikani')),
              ),
            )
          else if (url.hasError)
            const Center(child: Text('Picha haipatikani')),
        ],
      );
    }

    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(width: w, height: h, child: content),
    );
  }
}
