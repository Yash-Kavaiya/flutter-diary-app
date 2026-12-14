import 'package:material_ui/material_ui.dart';

/// Spacing on a 4 pt base grid. Use these instead of raw numbers so every
/// screen keeps the same rhythm.
abstract final class Space {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  /// Horizontal padding of every screen.
  static const page = 20.0;
}

/// Corner radii (Material 3 shape scale, rounded up a little for warmth).
abstract final class Radii {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 28.0;

  static const card = BorderRadius.all(Radius.circular(xl));
  static const tile = BorderRadius.all(Radius.circular(lg));
  static const media = BorderRadius.all(Radius.circular(lg));
}

/// Motion. Durations and curves follow the Material 3 motion spec.
abstract final class Motion {
  static const short = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 300);
  static const long = Duration(milliseconds: 450);

  static const emphasized = Easing.emphasizedDecelerate;
  static const standard = Easing.standard;
}

/// Font families bundled in assets/fonts.
abstract final class Fonts {
  /// Serif for display moments: greetings, headlines, entry titles.
  static const display = 'Fraunces';

  /// Sans for everything else.
  static const text = 'GoogleSans';
}

/// A sized gap that reads well in Column/Row children lists.
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}
