import 'package:diary_app/features/drawing/domain/stroke.dart';
import 'package:diary_app/features/entries/domain/entry_block.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('drawing survives a JSON round trip through a block payload', () {
    const drawing = Drawing(
      width: 300,
      height: 200,
      strokes: [
        Stroke(
          points: [Offset(1, 2), Offset(3.25, 4.75)],
          color: 0xFF000000,
          width: 4,
        ),
        Stroke(
          points: [Offset(10, 10)],
          color: 0xFFFF0000,
          width: 16,
          isEraser: true,
        ),
      ],
    );
    final block = DrawingBlock(drawing);
    final decoded =
        EntryBlock.decode('drawing', block.encodePayload()) as DrawingBlock;

    expect(decoded.drawing.width, 300);
    expect(decoded.drawing.strokes, hasLength(2));
    expect(decoded.drawing.strokes.first.points.last, const Offset(3.3, 4.8));
    expect(decoded.drawing.strokes.last.isEraser, isTrue);
  });

  test('every block type decodes back to the same type', () {
    const blocks = <EntryBlock>[
      TextBlock('hello'),
      ImageBlock(path: 'a.jpg', caption: 'sunset'),
      TranscriptBlock(text: 'spoken', localeId: 'hi_IN'),
    ];
    for (final b in blocks) {
      final back = EntryBlock.decode(b.type.name, b.encodePayload());
      expect(back.type, b.type);
      expect(back.toPayload(), b.toPayload());
    }
  });
}
