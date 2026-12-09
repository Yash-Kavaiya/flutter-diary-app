import 'package:material_ui/material_ui.dart';

import '../../../entries/domain/diary_entry.dart';

/// Five faces for the quick mood check-in. Tapping the selected face clears it.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var mood = 1; mood <= 5; mood++)
          Tooltip(
            message: Mood.label(mood),
            child: ChoiceChip(
              key: Key('mood-$mood'),
              label: Text(
                Mood.face(mood),
                style: const TextStyle(fontSize: 22),
              ),
              showCheckmark: false,
              selected: value == mood,
              onSelected: (_) => onChanged(value == mood ? null : mood),
            ),
          ),
      ],
    );
  }
}

class ActivityChips extends StatelessWidget {
  const ActivityChips({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final a in defaultActivities)
          FilterChip(
            label: Text(a),
            selected: selected.contains(a),
            onSelected: (on) =>
                onChanged(on ? {...selected, a} : ({...selected}..remove(a))),
          ),
      ],
    );
  }
}
