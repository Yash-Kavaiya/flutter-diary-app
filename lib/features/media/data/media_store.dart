import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'media_store.g.dart';

/// Picks photos and keeps them in the app's private folder.
///
/// Images are resized to about 1600 px. Per-file encryption and EXIF
/// stripping from the plan come with the media phase.
class MediaStore {
  MediaStore([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  static const _uuid = Uuid();

  Future<Directory> mediaDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'media'));
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  /// Returns paths relative to [mediaDir].
  Future<List<String>> pickImages({bool fromCamera = false}) async {
    final files = fromCamera
        ? [
            ?await _picker.pickImage(
              source: ImageSource.camera,
              maxWidth: 1600,
              imageQuality: 85,
            ),
          ]
        : await _picker.pickMultiImage(maxWidth: 1600, imageQuality: 85);
    final dir = await mediaDir();
    final saved = <String>[];
    for (final f in files) {
      final name = '${_uuid.v7()}${p.extension(f.path)}';
      await File(f.path).copy(p.join(dir.path, name));
      saved.add(name);
    }
    return saved;
  }

  Future<File> resolve(String relativePath) async =>
      File(p.join((await mediaDir()).path, relativePath));
}

@Riverpod(keepAlive: true)
MediaStore mediaStore(Ref ref) => MediaStore();
