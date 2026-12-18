import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models/habit.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../../state/app_controllers.dart';
import 'habit_editor_sheet.dart';

enum _HabitsView { active, archived }

/// Dedicated Habits library screen for managing schedules, targets, and archives.
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({
    super.key,
    required this.habitController,
    required this.onCreateHabit,
  });

  final HabitController habitController;
  final Future<void> Function({HabitDraft? initialDraft}) onCreateHabit;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  _HabitsView _view = _HabitsView.active;

  Future<void> _editHabit(BuildContext context, Habit habit) async {
    final result = await showHabitEditorSheet(
      context,
      existing: habit,
      onRequestReminderPermission:
          widget.habitController.reminders.requestPermissionIfNeeded,
    );
    if (result == null || !context.mounted) return;

    String? error;
    if (result.deleteRequested) {
      error = await widget.habitController.deleteHabit(habit.id);
    } else if (result.toggleArchiveRequested) {
      error = await widget.habitController.toggleArchive(habit);
    } else if (result.draft != null) {
      final d = result.draft!;
      error = await widget.habitController.updateHabit(
        habit.copyWith(
          title: d.title,
          description: d.description,
          iconKey: d.iconKey,
          colorKey: d.colorKey,
          frequency: d.frequency,
          targetDays: d.targetDays,
          targetCount: d.targetCount,
          reminderTime: d.reminderTime,
          clearReminderTime: d.reminderTime == null,
        ),
      );
    }

    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final brightness = Theme.of(context).brightness;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.habitController,
      builder: (context, _) {
        final active = widget.habitController.activeHabits;
        final archived = widget.habitController.archivedHabits;
        final shown = _view == _HabitsView.active ? active : archived;

        return RefreshIndicator(
          onRefresh: widget.habitController.loadAll,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 128),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Habits', style: textTheme.headlineMedium),
                        const SizedBox(height: 2),
                        Text(
                          '${active.length} active  •  ${archived.length} archived',
                          style: textTheme.bodyMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  PebbleGradientButton(
                    onPressed: () => widget.onCreateHabit(),
                    height: 44,
                    radius: 16,
                    expand: false,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 18),
                        SizedBox(width: 6),
                        Text('New'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedButton<_HabitsView>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: _HabitsView.active,
                    label: Text('Active (${active.length})'),
                  ),
                  ButtonSegment(
                    value: _HabitsView.archived,
                    label: Text('Archived (${archived.length})'),
                  ),
                ],
                selected: {_view},
                onSelectionChanged: (set) => setState(() => _view = set.first),
              ),
              const SizedBox(height: 14),
              if (widget.habitController.isLoading &&
                  !widget.habitController.hasLoaded)
                for (var i = 0; i < 4; i++) ...[
                  const ShimmerHabitCard(),
                  const SizedBox(height: 10),
                ]
              else if (shown.isEmpty)
                BotanicalCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _view == _HabitsView.active
                            ? 'No active habits yet'
                            : 'No archived habits',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _view == _HabitsView.active
                            ? 'Create a habit with your preferred schedule and daily count.'
                            : 'Archived habits stay paused here while keeping their history.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                )
              else
                for (final habit in shown) ...[
                  _HabitLibraryCard(
                    habit: habit,
                    tone: AppPalette.toneFor(habit.colorKey, brightness),
                    currentStreak:
                        widget.habitController.statsFor(habit).currentStreak,
                    bestStreak:
                        widget.habitController.statsFor(habit).bestStreak,
                    colors: colors,
                    onTap: () => _editHabit(context, habit),
                    onToggleArchive: () =>
                        widget.habitController.toggleArchive(habit),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _HabitLibraryCard extends StatelessWidget {
  const _HabitLibraryCard({
    required this.habit,
    required this.tone,
    required this.currentStreak,
    required this.bestStreak,
    required this.colors,
    required this.onTap,
    required this.onToggleArchive,
  });

  final Habit habit;
  final HabitTone tone;
  final int currentStreak;
  final int bestStreak;
  final HappitsColors colors;
  final VoidCallback onTap;
  final VoidCallback onToggleArchive;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BotanicalCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tone.wash,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(habit.icon, size: 22, color: tone.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  '${habit.scheduleSummary}  ·  ${habit.targetCount}x/day${habit.reminderTime != null ? '  ·  ${habit.reminderTime}' : ''}  ·  Best ${bestStreak}d',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (habit.isArchived)
            TextButton(
              onPressed: onToggleArchive,
              child: const Text('Restore'),
            )
          else
            Icon(
              Icons.chevron_right_rounded,
              color: colors.inkMuted,
            ),
        ],
      ),
    );
  }
}
