import 'package:material_ui/material_ui.dart';

import '../../../../app/design/diary_colors.dart';
import '../../../../app/design/tokens.dart';
import '../../../../shared/widgets/entry_meta.dart';
import '../../../../shared/widgets/mood_face.dart';
import '../../../entries/domain/diary_entry.dart';

/// Five faces for the quick mood check-in. Tapping the selected face clears
/// it. The chosen face grows and gets a ring; the others step back.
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
          _MoodOption(
            key: Key('mood-$mood'),
            mood: mood,
            selected: value == mood,
            dimmed: value != null && value != mood,
            onTap: () => onChanged(value == mood ? null : mood),
          ),
      ],
    );
  }
}

class _MoodOption extends StatelessWidget {
  const _MoodOption({
    super.key,
    required this.mood,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final int mood;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final color = DiaryColors.of(context).mood(mood);
    return Semantics(
      button: true,
      selected: selected,
      label: Mood.label(mood),
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: Motion.medium,
                curve: Motion.emphasized,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 2.5,
                    color: selected ? color : Colors.transparent,
                  ),
                ),
                child: AnimatedScale(
                  scale: selected ? 1.08 : (dimmed ? 0.86 : 1),
                  duration: Motion.medium,
                  curve: Motion.emphasized,
                  child: AnimatedOpacity(
                    opacity: dimmed ? 0.45 : 1,
                    duration: Motion.medium,
                    child: MoodFace(mood, size: 46),
                  ),
                ),
              ),
              const Gap(Space.xs),
              AnimatedDefaultTextStyle(
                duration: Motion.short,
                style: text.labelMedium!.copyWith(
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                ),
                child: Text(Mood.label(mood)),
              ),
            ],
          ),
        ),
      ),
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
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (final a in defaultActivities)
          FilterChip(
            avatar: Icon(
              activityIcon(a),
              size: 18,
              color: selected.contains(a)
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
            ),
            label: Text(activityLabel(a)),
            selected: selected.contains(a),
            onSelected: (on) =>
                onChanged(on ? {...selected, a} : ({...selected}..remove(a))),
          ),
      ],
    );
  }
}
