import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/media_store.dart';

/// Shows a photo stored in the app's private media folder.
class MediaImage extends ConsumerWidget {
  const MediaImage(this.relativePath, {super.key, this.height = 200});

  final String relativePath;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<File>(
      future: ref.read(mediaStoreProvider).resolve(relativePath),
      builder: (context, snapshot) {
        final file = snapshot.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: file == null || !file.existsSync()
                ? const ColoredBox(
                    color: Colors.black12,
                    child: Icon(Icons.image_not_supported_outlined),
                  )
                : Image.file(file, fit: BoxFit.cover),
          ),
        );
      },
    );
  }
}
