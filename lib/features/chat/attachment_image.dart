import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

/// Picha kutoka bucket binafsi (inapata link ya muda), bofya kuona kubwa.
class AttachmentImage extends ConsumerWidget {
  const AttachmentImage({super.key, required this.bucket, required this.path, this.maxHeight = 240});

  final String bucket;
  final String path;
  final double maxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(signedUrlProvider((bucket: bucket, path: path)));
    return url.when(
      loading: () => SizedBox(height: maxHeight / 2, child: const Center(child: CircularProgressIndicator())),
      error: (e, _) => const Text('Picha haipatikani'),
      data: (u) => GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => Dialog(
            child: InteractiveViewer(child: Image.network(u)),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 360),
            child: Image.network(
              u,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Text('Picha haipatikani'),
            ),
          ),
        ),
      ),
    );
  }
}
