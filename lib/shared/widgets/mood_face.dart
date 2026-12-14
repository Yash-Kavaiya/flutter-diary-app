import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/design/diary_colors.dart';
import '../../features/entries/domain/diary_entry.dart';

/// A hand-drawn style face for a mood from 1 (awful) to 5 (great), painted
/// on that mood's colour. Drawn rather than an emoji, so it looks the same on
/// every phone and matches the app's palette.
class MoodFace extends StatelessWidget {
  const MoodFace(this.mood, {super.key, this.size = 32});

  final int mood;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = DiaryColors.of(context);
    return Semantics(
      label: Mood.label(mood),
      child: CustomPaint(
        size: Size.square(size),
        painter: _FacePainter(
          mood: mood,
          fill: colors.mood(mood),
          ink: colors.onMood,
        ),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter({required this.mood, required this.fill, required this.ink});

  final int mood;
  final Color fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r, Paint()..color = fill);

    final inkPaint = Paint()
      ..color = ink.withValues(alpha: 0.86)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.4, size.width * 0.075);

    // Eyes.
    final eyeY = c.dy - r * 0.18;
    final eyeDx = r * 0.36;
    final eyeR = math.max(1.2, r * 0.11);
    final eyeFill = Paint()..color = inkPaint.color;
    if (mood == 5) {
      // Happy, closed eyes: little arcs.
      for (final dx in [-eyeDx, eyeDx]) {
        final rect = Rect.fromCenter(
          center: Offset(c.dx + dx, eyeY + eyeR * 0.6),
          width: eyeR * 3,
          height: eyeR * 2.6,
        );
        canvas.drawArc(rect, math.pi, math.pi, false, inkPaint);
      }
    } else {
      canvas.drawCircle(Offset(c.dx - eyeDx, eyeY), eyeR, eyeFill);
      canvas.drawCircle(Offset(c.dx + eyeDx, eyeY), eyeR, eyeFill);
    }

    // Mouth: a curve whose bend follows the mood.
    final mouthY = c.dy + r * 0.32;
    final halfW = r * (mood == 3 ? 0.3 : 0.38);
    final bend = switch (mood) {
      1 => -0.34,
      2 => -0.18,
      3 => 0.0,
      4 => 0.22,
      _ => 0.4,
    };
    final path = Path()
      ..moveTo(c.dx - halfW, mouthY - bend * r * 0.35)
      ..quadraticBezierTo(
        c.dx,
        mouthY + bend * r * 0.65,
        c.dx + halfW,
        mouthY - bend * r * 0.35,
      );
    if (mood == 5) {
      // Open smile.
      path.close();
      canvas.drawPath(path, Paint()..color = inkPaint.color);
    } else {
      canvas.drawPath(path, inkPaint);
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.mood != mood || old.fill != fill || old.ink != ink;
}

/// A small pill with the face and the mood's name.
class MoodPill extends StatelessWidget {
  const MoodPill(this.mood, {super.key});

  final int mood;

  @override
  Widget build(BuildContext context) {
    final colors = DiaryColors.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(3, 3, 10, 3),
      decoration: BoxDecoration(
        color: colors.mood(mood).withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MoodFace(mood, size: 20),
          const SizedBox(width: 6),
          Text(Mood.label(mood), style: text.labelMedium),
        ],
      ),
    );
  }
}
