import 'package:material_ui/material_ui.dart';

/// Colours outside the Material colour roles: one hue per mood, plus the
/// paper tone used behind drawings.
@immutable
class DiaryColors extends ThemeExtension<DiaryColors> {
  const DiaryColors({
    required this.moods,
    required this.onMood,
    required this.paper,
    required this.streak,
  });

  /// Mood 1 (awful) to 5 (great).
  final List<Color> moods;

  /// Ink colour for faces drawn on a mood colour.
  final Color onMood;

  /// Background behind drawings, in both themes.
  final Color paper;

  /// Accent for streaks.
  final Color streak;

  static const light = DiaryColors(
    moods: [
      Color(0xFF8C7BD8), // awful: dusk violet
      Color(0xFF6FA3D9), // bad: rain blue
      Color(0xFFE8BF52), // okay: sand
      Color(0xFF6DBA8A), // good: sage
      Color(0xFFF08C55), // great: sunrise
    ],
    onMood: Color(0xFF2A1F17),
    paper: Color(0xFFFFFCF6),
    streak: Color(0xFFE2643A),
  );

  static const dark = DiaryColors(
    moods: [
      Color(0xFFA99BEA),
      Color(0xFF8DBBEA),
      Color(0xFFF0CE72),
      Color(0xFF8BCDA3),
      Color(0xFFF7A576),
    ],
    onMood: Color(0xFF231A13),
    paper: Color(0xFFFFFCF6),
    streak: Color(0xFFFF9466),
  );

  Color mood(int mood) => moods[(mood - 1).clamp(0, 4)];

  static DiaryColors of(BuildContext context) =>
      Theme.of(context).extension<DiaryColors>() ?? light;

  @override
  DiaryColors copyWith({
    List<Color>? moods,
    Color? onMood,
    Color? paper,
    Color? streak,
  }) => DiaryColors(
    moods: moods ?? this.moods,
    onMood: onMood ?? this.onMood,
    paper: paper ?? this.paper,
    streak: streak ?? this.streak,
  );

  @override
  DiaryColors lerp(DiaryColors? other, double t) {
    if (other == null) return this;
    return DiaryColors(
      moods: [
        for (var i = 0; i < moods.length; i++)
          Color.lerp(moods[i], other.moods[i], t)!,
      ],
      onMood: Color.lerp(onMood, other.onMood, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      streak: Color.lerp(streak, other.streak, t)!,
    );
  }
}
