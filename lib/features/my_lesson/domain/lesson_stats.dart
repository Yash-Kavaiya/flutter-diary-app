import '../../entries/domain/diary_entry.dart';

/// Numbers My Lesson shows. All of them are computed on the phone with plain
/// code; the AI (later) only writes the narrative around these numbers.
class LessonStats {
  const LessonStats({
    required this.entryCount,
    required this.activeDays,
    required this.currentStreak,
    required this.averageMood,
    required this.modeCounts,
    required this.correlations,
    this.recentDays = const [],
    this.totalWords = 0,
  });

  final int entryCount;
  final int activeDays;
  final int currentStreak;
  final double? averageMood;
  final Map<String, int> modeCounts;
  final List<ActivityCorrelation> correlations;

  /// The last [trendDays] days, oldest first, for the mood chart and the
  /// week strip on the home screen.
  final List<DayMood> recentDays;

  /// Words written and dictated across every entry.
  final int totalWords;

  /// Length of [recentDays].
  static const trendDays = 14;

  /// Minimum days in each group before a correlation is shown.
  static const minDaysPerGroup = 5;

  /// Minimum gap in mean mood (on the 1 to 5 scale) worth mentioning.
  static const minMoodGap = 0.5;

  static LessonStats compute(List<DiaryEntry> entries, {DateTime? today}) {
    final now = today ?? DateTime.now();
    final days = <DateTime, List<DiaryEntry>>{};
    final modeCounts = <String, int>{};
    for (final e in entries) {
      days.putIfAbsent(_day(e.createdAt), () => []).add(e);
      for (final m in e.modesUsed) {
        modeCounts[m] = (modeCounts[m] ?? 0) + 1;
      }
    }

    // Mood per day: mean of that day's moods.
    final dayMood = <DateTime, double>{};
    final dayActivities = <DateTime, Set<String>>{};
    days.forEach((day, list) {
      final moods = [
        for (final e in list)
          if (e.mood != null) e.mood!,
      ];
      if (moods.isNotEmpty) {
        dayMood[day] = moods.reduce((a, b) => a + b) / moods.length;
      }
      dayActivities[day] = {for (final e in list) ...e.activities};
    });

    final average = dayMood.isEmpty
        ? null
        : dayMood.values.reduce((a, b) => a + b) / dayMood.length;

    final lastDay = _day(now);
    final recent = [
      for (var i = trendDays - 1; i >= 0; i--)
        () {
          final day = DateTime(lastDay.year, lastDay.month, lastDay.day - i);
          return DayMood(
            day: day,
            mood: dayMood[day],
            entries: days[day]?.length ?? 0,
          );
        }(),
    ];

    return LessonStats(
      entryCount: entries.length,
      recentDays: recent,
      totalWords: entries.fold(0, (sum, e) => sum + e.wordCount),
      activeDays: days.length,
      currentStreak: _streak(days.keys.toSet(), _day(now)),
      averageMood: average,
      modeCounts: modeCounts,
      correlations: _correlations(dayMood, dayActivities),
    );
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Consecutive days with an entry, ending today or yesterday.
  static int _streak(Set<DateTime> activeDays, DateTime today) {
    var cursor = activeDays.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  static List<ActivityCorrelation> _correlations(
    Map<DateTime, double> dayMood,
    Map<DateTime, Set<String>> dayActivities,
  ) {
    final activities = {for (final a in dayActivities.values) ...a};
    final result = <ActivityCorrelation>[];
    for (final activity in activities) {
      final withIt = <double>[];
      final without = <double>[];
      dayMood.forEach((day, mood) {
        (dayActivities[day]!.contains(activity) ? withIt : without).add(mood);
      });
      if (withIt.length < minDaysPerGroup || without.length < minDaysPerGroup) {
        continue;
      }
      final gap = _mean(withIt) - _mean(without);
      if (gap.abs() >= minMoodGap) {
        result.add(
          ActivityCorrelation(
            activity: activity,
            moodWith: _mean(withIt),
            moodWithout: _mean(without),
            daysWith: withIt.length,
            daysWithout: without.length,
          ),
        );
      }
    }
    result.sort((a, b) => b.gap.abs().compareTo(a.gap.abs()));
    return result;
  }

  static double _mean(List<double> xs) =>
      xs.reduce((a, b) => a + b) / xs.length;
}

/// One day in the recent trend.
class DayMood {
  const DayMood({required this.day, required this.mood, required this.entries});

  final DateTime day;

  /// Mean mood of the day's check-ins, or null when there were none.
  final double? mood;

  /// Number of entries written that day.
  final int entries;
}

class ActivityCorrelation {
  const ActivityCorrelation({
    required this.activity,
    required this.moodWith,
    required this.moodWithout,
    required this.daysWith,
    required this.daysWithout,
  });

  final String activity;
  final double moodWith;
  final double moodWithout;
  final int daysWith;
  final int daysWithout;

  double get gap => moodWith - moodWithout;

  String describe() {
    final direction = gap > 0 ? 'better' : 'lower';
    return 'Your mood tends to be $direction on days with $activity '
        '(${moodWith.toStringAsFixed(1)} vs ${moodWithout.toStringAsFixed(1)}, '
        '$daysWith and $daysWithout days).';
  }
}
