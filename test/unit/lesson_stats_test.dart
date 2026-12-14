import 'package:diary_app/features/entries/domain/diary_entry.dart';
import 'package:diary_app/features/entries/domain/entry_block.dart';
import 'package:diary_app/features/my_lesson/domain/lesson_stats.dart';
import 'package:flutter_test/flutter_test.dart';

DiaryEntry _entry(
  DateTime day, {
  int? mood,
  List<String> activities = const [],
}) => DiaryEntry(
  id: day.toIso8601String(),
  journalId: 'j',
  createdAt: day,
  updatedAt: day,
  title: '',
  mood: mood,
  activities: activities,
  blocks: const [TextBlock('a day')],
);

void main() {
  final today = DateTime(2026, 12, 9);
  DateTime daysAgo(int n) =>
      DateTime(today.year, today.month, today.day - n, 20);

  test('streak counts consecutive days ending today', () {
    final entries = [
      for (final n in [0, 1, 2, 4]) _entry(daysAgo(n), mood: 3),
    ];
    final stats = LessonStats.compute(entries, today: today);
    expect(stats.currentStreak, 3);
    expect(stats.activeDays, 4);
    expect(stats.averageMood, 3);
  });

  test('shows a correlation only with enough days and a big enough gap', () {
    final entries = [
      // 5 exercise days at mood 5, 5 other days at mood 3.
      for (var n = 0; n < 5; n++)
        _entry(daysAgo(n), mood: 5, activities: ['exercise']),
      for (var n = 5; n < 10; n++) _entry(daysAgo(n), mood: 3),
    ];
    final stats = LessonStats.compute(entries, today: today);
    expect(stats.correlations, hasLength(1));
    expect(stats.correlations.single.activity, 'exercise');
    expect(stats.correlations.single.gap, closeTo(2, 1e-9));
  });

  test('hides a correlation when one group has fewer than 5 days', () {
    final entries = [
      for (var n = 0; n < 4; n++)
        _entry(daysAgo(n), mood: 5, activities: ['travel']),
      for (var n = 4; n < 12; n++) _entry(daysAgo(n), mood: 2),
    ];
    expect(LessonStats.compute(entries, today: today).correlations, isEmpty);
  });

  test('recent days run oldest first and end today', () {
    final entries = [
      _entry(daysAgo(0), mood: 5),
      _entry(daysAgo(0), mood: 3),
      _entry(daysAgo(2)),
    ];
    final stats = LessonStats.compute(entries, today: today);
    expect(stats.recentDays, hasLength(LessonStats.trendDays));
    expect(stats.recentDays.last.day, DateTime(2026, 12, 9));
    expect(stats.recentDays.last.mood, 4);
    expect(stats.recentDays.last.entries, 2);
    final twoDaysAgo = stats.recentDays[LessonStats.trendDays - 3];
    expect(twoDaysAgo.entries, 1);
    expect(twoDaysAgo.mood, isNull);
    expect(stats.totalWords, 6);
  });
}
