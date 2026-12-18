import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models/habit.dart';
import '../../shared/widgets/botanical_card.dart';

/// Friendly first-run habit picker modeled after the clean circular-select onboarding flow.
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
      colorKey: 'forest',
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
      colorKey: 'berry',
    ),
    HabitDraft(
      title: 'Meditate',
      description: 'Morning',
      iconKey: 'spa',
      colorKey: 'blossom',
    ),
    HabitDraft(
      title: 'Stretch',
      description: 'Morning',
      iconKey: 'meditate',
      colorKey: 'apricot',
    ),
    HabitDraft(
      title: 'Write in my journal',
      description: 'Evening',
      iconKey: 'journal',
      colorKey: 'blossom',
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
    final chosen = _selectedIndices
        .map((i) => HabitPickerOnboarding.curatedStarters[i])
        .toList();
    await widget.onAddHabits(chosen);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final brightness = Theme.of(context).brightness;
    final textTheme = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;
    final count = _selectedIndices.length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            children: [
              Text('Hi, ${widget.userName}.', style: textTheme.displaySmall),
              const SizedBox(height: 8),
              Text(
                'What would you like to do each day?',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Pick a few to try. You can change the days and goals or add your own later.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              for (var i = 0;
                  i < HabitPickerOnboarding.curatedStarters.length;
                  i++) ...[
                _StarterHabitRow(
                  draft: HabitPickerOnboarding.curatedStarters[i],
                  tone: AppPalette.toneFor(
                    HabitPickerOnboarding.curatedStarters[i].colorKey,
                    brightness,
                  ),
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          decoration: BoxDecoration(
            color: colors.canvas,
            border: Border(top: BorderSide(color: colors.border.withValues(alpha: 0.6))),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: count == 0 || _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: count == 0
                        ? colors.inkMuted.withValues(alpha: 0.45)
                        : primary,
                    disabledBackgroundColor:
                        colors.inkMuted.withValues(alpha: 0.42),
                    disabledForegroundColor: Colors.white,
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              count == 0
                                  ? 'Choose a habit'
                                  : 'Continue with $count ${count == 1 ? 'habit' : 'habits'}',
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _saving ? null : widget.onSkipBlank,
                  child: const Text('Start with a blank day'),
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
    required this.tone,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final HabitDraft draft;
  final HabitTone tone;
  final bool selected;
  final HappitsColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BotanicalCard(
      onTap: onTap,
      borderRadius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderColor: selected ? tone.accent : colors.border,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: tone.wash,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              HabitIconCatalog.resolve(draft.iconKey),
              size: 23,
              color: tone.accent,
            ),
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
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: selected ? tone.accent : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? tone.accent : colors.border,
                width: 1.8,
              ),
            ),
            child: selected
                ? Icon(Icons.check_rounded, size: 17, color: tone.onAccent)
                : null,
          ),
        ],
      ),
    );
  }
}
