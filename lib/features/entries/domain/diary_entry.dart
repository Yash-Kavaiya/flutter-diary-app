import 'entry_block.dart';

/// A diary entry as the UI sees it.
class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.journalId,
    required this.createdAt,
    required this.updatedAt,
    required this.title,
    required this.blocks,
    this.mood,
    this.activities = const [],
    this.isFavorite = false,
  });

  final String id;
  final String journalId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String title;
  final int? mood;
  final List<String> activities;
  final bool isFavorite;
  final List<EntryBlock> blocks;

  /// Plain text of the entry: typed text and transcripts.
  String get plainText => blocks
      .map(
        (b) => switch (b) {
          TextBlock(:final text) => text,
          TranscriptBlock(:final text) => text,
          _ => '',
        },
      )
      .where((t) => t.trim().isNotEmpty)
      .join('\n\n');

  int get wordCount =>
      plainText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

  Set<String> get modesUsed => {
    for (final b in blocks)
      switch (b) {
        TextBlock() => 'text',
        DrawingBlock() => 'drawing',
        ImageBlock() => 'image',
        TranscriptBlock() => 'voice',
      },
  };
}

/// Mood scale used by the quick check-in.
class Mood {
  const Mood._();

  static const faces = ['😞', '🙁', '😐', '🙂', '😄'];
  static const labels = ['Awful', 'Bad', 'Okay', 'Good', 'Great'];

  static String face(int mood) => faces[mood - 1];
  static String label(int mood) => labels[mood - 1];
}

/// Activity chips offered in the check-in. Free text tags come later.
const defaultActivities = [
  'work',
  'study',
  'family',
  'friends',
  'exercise',
  'sleep',
  'travel',
  'creative',
  'spiritual',
];
