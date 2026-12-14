import 'package:material_ui/material_ui.dart';

/// Icons for the activity tags offered in the check-in.
IconData activityIcon(String activity) => switch (activity) {
  'work' => Icons.work_outline_rounded,
  'study' => Icons.school_outlined,
  'family' => Icons.family_restroom_rounded,
  'friends' => Icons.diversity_3_outlined,
  'exercise' => Icons.directions_run_rounded,
  'sleep' => Icons.bedtime_outlined,
  'travel' => Icons.flight_takeoff_rounded,
  'creative' => Icons.palette_outlined,
  'spiritual' => Icons.self_improvement_rounded,
  _ => Icons.label_outline_rounded,
};

/// Capitalised label for an activity tag.
String activityLabel(String activity) => activity.isEmpty
    ? activity
    : activity[0].toUpperCase() + activity.substring(1);

/// How an entry was made: typing, drawing, photos or voice.
class JournalMode {
  const JournalMode(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static const all = [
    JournalMode('text', 'Writing', Icons.edit_note_rounded),
    JournalMode('drawing', 'Drawing', Icons.brush_outlined),
    JournalMode('image', 'Photos', Icons.photo_outlined),
    JournalMode('voice', 'Voice', Icons.mic_none_rounded),
  ];

  static JournalMode of(String key) =>
      all.firstWhere((m) => m.key == key, orElse: () => all.first);
}
