import 'package:material_ui/material_ui.dart';

import '../../../../app/design/diary_colors.dart';

import '../../domain/stroke.dart';

/// Paints strokes. Used by the live canvas and by thumbnails, which pass a
/// [scale] to fit a drawing into a smaller box.
class StrokesPainter extends CustomPainter {
  StrokesPainter(this.strokes, {this.scale = 1});

  final List<Stroke> strokes;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.scale(scale);
    for (final s in strokes) {
      final paint = Paint()
        ..color = Color(s.color)
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..blendMode = s.isEraser ? BlendMode.clear : BlendMode.srcOver;
      if (s.points.length == 1) {
        canvas.drawCircle(
          s.points.first,
          s.width / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (var i = 1; i < s.points.length; i++) {
        path.lineTo(s.points[i].dx, s.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StrokesPainter oldDelegate) => true;
}

/// A drawing scaled to fit its box, for the timeline and the editor.
class DrawingThumbnail extends StatelessWidget {
  const DrawingThumbnail(this.drawing, {super.key, this.height = 160});

  final Drawing drawing;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : drawing.width;
        final scale = [
          width / drawing.width,
          height / drawing.height,
        ].reduce((a, b) => a < b ? a : b);
        return Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: DiaryColors.of(context).paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: CustomPaint(
            painter: StrokesPainter(drawing.strokes, scale: scale),
          ),
        );
      },
    );
  }
}
