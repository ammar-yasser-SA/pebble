import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../data/models/habit.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../../state/app_controllers.dart';
import 'habit_editor_sheet.dart';

enum _HabitsView { active, archived }

/// Titanium-glass Habits library (Atmosphere 03 — Liquid Mercury & Chrome).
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
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.habitController,
      builder: (context, _) {
        final active = widget.habitController.activeHabits;
        final archived = widget.habitController.archivedHabits;
        final shown = _view == _HabitsView.active ? active : archived;

        return RefreshIndicator(
          color: colors.accent,
          onRefresh: widget.habitController.loadAll,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 128),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Habits', style: textTheme.displaySmall),
                        const SizedBox(height: 4),
                        Text(
                          '${active.length} active · ${archived.length} archived',
                          style: textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  PebbleGradientButton(
                    onPressed: () => widget.onCreateHabit(),
                    height: 42,
                    radius: 999,
                    expand: false,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 18),
                        SizedBox(width: 4),
                        Text('New'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _TabPill(
                    label: 'Active (${active.length})',
                    selected: _view == _HabitsView.active,
                    onTap: () => setState(() => _view = _HabitsView.active),
                  ),
                  _TabPill(
                    label: 'Archived (${archived.length})',
                    selected: _view == _HabitsView.archived,
                    onTap: () => setState(() => _view = _HabitsView.archived),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (widget.habitController.isLoading &&
                  !widget.habitController.hasLoaded) ...[
                const ShimmerHabitCard(),
                const SizedBox(height: 10),
                const ShimmerHabitCard(),
              ] else if (shown.isEmpty)
                BotanicalCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _view == _HabitsView.active
                            ? 'No active habits yet'
                            : 'Nothing archived',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _view == _HabitsView.active
                            ? 'Create a habit with your preferred schedule and daily count.'
                            : 'Archived habits stay paused here while keeping all history.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                )
              else
                for (final habit in shown) ...[
                  BotanicalCard(
                    onTap: () => _editHabit(context, habit),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          habit.icon,
                          size: 20,
                          color: habit.isArchived
                              ? colors.inkMuted
                              : colors.accent,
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
                                '${habit.scheduleSummary} · ${habit.targetCount}x/day${habit.reminderTime != null ? ' · ${habit.reminderTime}' : ''} · Best ${widget.habitController.statsFor(habit).bestStreak}d',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (habit.isArchived)
                          TextButton(
                            onPressed: () =>
                                widget.habitController.toggleArchive(habit),
                            child: Text(
                              'Restore',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: colors.inkMuted,
                          ),
                      ],
                    ),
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

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? colors.border : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: selected ? colors.ink : colors.inkMuted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
