import 'package:material_ui/material_ui.dart';

import '../../app/design/tokens.dart';

/// Fades and lifts a child into place when it first appears. Items with a
/// higher [index] start a little later, so lists cascade in. Uses no timers,
/// so it is safe in widget tests.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  static const _step = 50;
  static const _maxStagger = 6;

  @override
  Widget build(BuildContext context) {
    final delay = _step * index.clamp(0, _maxStagger);
    final total = Motion.long.inMilliseconds + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Motion.emphasized),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 16),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
