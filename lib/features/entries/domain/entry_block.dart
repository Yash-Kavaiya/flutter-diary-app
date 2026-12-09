import 'dart:convert';

import '../../drawing/domain/stroke.dart';

/// The kinds of content one diary entry can mix.
enum BlockType { text, drawing, image, transcript }

/// One piece of an entry. Stored as `type` + JSON `payload`.
sealed class EntryBlock {
  const EntryBlock();

  BlockType get type;
  Map<String, Object?> toPayload();

  String encodePayload() => jsonEncode(toPayload());

  static EntryBlock decode(String type, String payload) {
    final json = (jsonDecode(payload) as Map).cast<String, Object?>();
    return switch (BlockType.values.byName(type)) {
      BlockType.text => TextBlock(json['text'] as String? ?? ''),
      BlockType.drawing => DrawingBlock(
        Drawing.fromJson((json['drawing'] as Map).cast<String, Object?>()),
      ),
      BlockType.image => ImageBlock(
        path: json['path'] as String,
        caption: json['caption'] as String? ?? '',
      ),
      BlockType.transcript => TranscriptBlock(
        text: json['text'] as String? ?? '',
        localeId: json['locale'] as String?,
      ),
    };
  }
}

class TextBlock extends EntryBlock {
  const TextBlock(this.text);
  final String text;

  @override
  BlockType get type => BlockType.text;

  @override
  Map<String, Object?> toPayload() => {'text': text};
}

class DrawingBlock extends EntryBlock {
  const DrawingBlock(this.drawing);
  final Drawing drawing;

  @override
  BlockType get type => BlockType.drawing;

  @override
  Map<String, Object?> toPayload() => {'drawing': drawing.toJson()};
}

class ImageBlock extends EntryBlock {
  const ImageBlock({required this.path, this.caption = ''});

  /// Path relative to the app's private media folder.
  final String path;
  final String caption;

  @override
  BlockType get type => BlockType.image;

  @override
  Map<String, Object?> toPayload() => {'path': path, 'caption': caption};
}

/// Text that came from speech-to-text. Kept apart from typed text so
/// My Lesson can compare voice days with writing days.
class TranscriptBlock extends EntryBlock {
  const TranscriptBlock({required this.text, this.localeId});
  final String text;
  final String? localeId;

  @override
  BlockType get type => BlockType.transcript;

  @override
  Map<String, Object?> toPayload() => {'text': text, 'locale': localeId};
}
