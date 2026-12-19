import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models/habit.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/pebble_motion.dart';

/// Sleek titanium-glass first-run starter picker.
class HabitPickerOnboarding extends StatefulWidget {
  const HabitPickerOnboarding({
    super.key,
    required this.userName,
    required this.onAddHabits,
    required this.onSkipBlank,
  });

  final String userName;
  final Future<void> Function(List<HabitDraft> selected) onAddHabits;
  final VoidCallback onSkipBlank;

  static const List<HabitDraft> curatedStarters = [
    HabitDraft(
      title: 'Drink water',
      description: 'Morning · 6 glasses',
      iconKey: 'water',
      colorKey: 'sage',
      targetCount: 6,
    ),
    HabitDraft(
      title: 'Take a walk',
      description: 'Afternoon',
      iconKey: 'walk',
      colorKey: 'sage',
    ),
    HabitDraft(
      title: 'Read before bed',
      description: 'Evening',
      iconKey: 'book',
      colorKey: 'sage',
    ),
    HabitDraft(
      title: 'Meditate',
      description: 'Morning',
      iconKey: 'spa',
      colorKey: 'sage',
    ),
    HabitDraft(
      title: 'Stretch',
      description: 'Morning',
      iconKey: 'meditate',
      colorKey: 'sage',
    ),
    HabitDraft(
      title: 'Write in my journal',
      description: 'Evening',
      iconKey: 'journal',
      colorKey: 'sage',
    ),
  ];

  @override
  State<HabitPickerOnboarding> createState() => _HabitPickerOnboardingState();
}

class _HabitPickerOnboardingState extends State<HabitPickerOnboarding> {
  final Set<int> _selectedIndices = {};
  bool _saving = false;

  void _toggle(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        _selectedIndices.add(index);
      }
    });
  }

  Future<void> _submit() async {
    if (_selectedIndices.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final chosen = _selectedIndices
          .map((i) => HabitPickerOnboarding.curatedStarters[i])
          .toList();
      await widget.onAddHabits(chosen);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;
    final count = _selectedIndices.length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
            children: [
              Text('Hi, ${widget.userName}.', style: textTheme.displaySmall),
              const SizedBox(height: 8),
              Text(
                'Pick a few daily habits to shape your rhythm.',
                style: textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: 22),
              for (var i = 0;
                  i < HabitPickerOnboarding.curatedStarters.length;
                  i++) ...[
                _StarterHabitRow(
                  draft: HabitPickerOnboarding.curatedStarters[i],
                  selected: _selectedIndices.contains(i),
                  colors: colors,
                  onTap: () => _toggle(i),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
          decoration: BoxDecoration(
            color: colors.canvas,
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PebbleGradientButton(
                  onPressed: count == 0 || _saving ? null : _submit,
                  child: _saving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : Text(
                          count == 0
                              ? 'Choose a habit'
                              : 'Start with $count ${count == 1 ? 'habit' : 'habits'}',
                        ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _saving ? null : widget.onSkipBlank,
                  child: Text(
                    'Start with a blank day',
                    style: textTheme.bodySmall?.copyWith(color: colors.inkMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StarterHabitRow extends StatelessWidget {
  const _StarterHabitRow({
    required this.draft,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final HabitDraft draft;
  final bool selected;
  final HappitsColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BotanicalCard(
      onTap: onTap,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderColor: selected ? colors.accent : null,
      child: Row(
        children: [
          Icon(
            HabitIconCatalog.resolve(draft.iconKey),
            size: 20,
            color: selected ? colors.accent : colors.inkMuted,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(draft.title, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(draft.description, style: textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: selected
                  ? colors.accent.withValues(alpha: isDark ? 0.18 : 0.12)
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? colors.accent
                    : colors.inkMuted.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: selected
                ? Icon(Icons.check_rounded, size: 16, color: colors.accent)
                : null,
          ),
        ],
      ),
    );
  }
}
