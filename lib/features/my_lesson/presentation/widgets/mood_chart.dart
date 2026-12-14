import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/design/diary_colors.dart';
import '../../../../app/design/tokens.dart';
import '../../../../shared/widgets/mood_face.dart';
import '../../domain/lesson_stats.dart';

/// A smooth mood curve over recent days, drawn in on first show. Days
/// without a check-in leave a gap in the line.
class MoodChart extends StatelessWidget {
  const MoodChart({super.key, required this.days, this.height = 150});

  final List<DayMood> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final colors = DiaryColors.of(context);
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            children: [
              // Mood scale on the left, great at the top.
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (var m = 5; m >= 1; m--) MoodFace(m, size: 16)],
              ),
              const Gap(Space.md),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Motion.emphasized,
                  builder: (context, progress, _) => CustomPaint(
                    size: Size.infinite,
                    painter: _MoodCurvePainter(
                      days: days,
                      progress: progress,
                      line: scheme.primary,
                      grid: scheme.outlineVariant,
                      surface: scheme.surfaceContainerLow,
                      moodColor: colors.mood,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Gap(Space.sm),
        Row(
          children: [
            const SizedBox(width: 16 + Space.md),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final (i, d) in days.indexed)
                    SizedBox(
                      width: 14,
                      child: Text(
                        DateFormat('E').format(d.day).substring(0, 1),
                        textAlign: TextAlign.center,
                        style: text.labelSmall?.copyWith(
                          color: i == days.length - 1
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MoodCurvePainter extends CustomPainter {
  _MoodCurvePainter({
    required this.days,
    required this.progress,
    required this.line,
    required this.grid,
    required this.surface,
    required this.moodColor,
  });

  final List<DayMood> days;
  final double progress;
  final Color line;
  final Color grid;
  final Color surface;
  final Color Function(int mood) moodColor;

  static const _dotRadius = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = _dotRadius + 2;
    const top = 8.0;
    final bottom = size.height - 8.0;
    double y(double mood) => bottom - (mood - 1) / 4 * (bottom - top);
    // Centres line up with the 14 px day labels under the chart.
    double x(int i) => days.length < 2
        ? size.width / 2
        : 7 + i * (size.width - 14) / (days.length - 1);

    // Grid: one faint line per mood level.
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var m = 1.0; m <= 5; m++) {
      canvas.drawLine(Offset(0, y(m)), Offset(size.width, y(m)), gridPaint);
    }

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(
        -inset,
        -inset,
        size.width * progress + 2 * inset,
        size.height + 2 * inset,
      ),
    );

    // Continuous runs of days with a mood.
    final runs = <List<Offset>>[];
    List<Offset>? run;
    for (var i = 0; i < days.length; i++) {
      final mood = days[i].mood;
      if (mood == null) {
        run = null;
        continue;
      }
      if (run == null) {
        run = [];
        runs.add(run);
      }
      run.add(Offset(x(i), y(mood)));
    }

    final linePaint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final points in runs) {
      if (points.length < 2) continue;
      final path = _smooth(points);
      final fill = Path.from(path)
        ..lineTo(points.last.dx, bottom)
        ..lineTo(points.first.dx, bottom)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [line.withValues(alpha: 0.22), line.withValues(alpha: 0)],
          ).createShader(Rect.fromLTRB(0, top, size.width, bottom)),
      );
      canvas.drawPath(path, linePaint);
    }

    // Dots in each day's mood colour.
    for (var i = 0; i < days.length; i++) {
      final mood = days[i].mood;
      if (mood == null) continue;
      final c = Offset(x(i), y(mood));
      canvas.drawCircle(c, _dotRadius + 2, Paint()..color = surface);
      canvas.drawCircle(
        c,
        _dotRadius,
        Paint()..color = moodColor(mood.round().clamp(1, 5)),
      );
    }
    canvas.restore();
  }

  /// A gentle curve through the points (horizontal tangents at each point,
  /// so it never overshoots the 1 to 5 range).
  Path _smooth(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (var i = 1; i < p.length; i++) {
      final a = p[i - 1];
      final b = p[i];
      final mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(_MoodCurvePainter old) =>
      old.progress != progress || old.days != days || old.line != line;
}
