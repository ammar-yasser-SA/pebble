import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/habit.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/pebble_artwork.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../../state/app_controllers.dart';
import '../habits/habit_editor_sheet.dart';
import '../onboarding/habit_picker_screen.dart';
import 'widgets/habit_tile.dart';
import 'widgets/week_strip.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.authController,
    required this.habitController,
    required this.onCreateHabit,
  });

  final AuthController authController;
  final HabitController habitController;
  final Future<void> Function({HabitDraft? initialDraft}) onCreateHabit;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _skippedOnboarding = false;
  bool _hideDone = false;

  Future<void> _handleEditHabit(BuildContext context, Habit habit) async {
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

  Future<void> _handleStepHabit(BuildContext context, Habit habit) async {
    final userId = widget.authController.user?.id;
    if (userId == null) return;
    final error =
        await widget.habitController.stepHabit(habit, userId: userId);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _handleAddOnboardingHabits(
    BuildContext context,
    List<HabitDraft> drafts,
  ) async {
    final userId = widget.authController.user?.id;
    if (userId == null) return;
    for (final draft in drafts) {
      final err =
          await widget.habitController.createHabit(draft, userId: userId);
      if (err != null && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.authController, widget.habitController]),
      builder: (context, _) {
        final user = widget.authController.user;
        final hc = widget.habitController;

        // First-run habit picker when signed in with zero habits yet.
        if (hc.hasLoaded &&
            hc.allHabits.isEmpty &&
            !_skippedOnboarding &&
            hc.error == null) {
          return HabitPickerOnboarding(
            userName: user?.greetingName ?? 'there',
            onAddHabits: (list) => _handleAddOnboardingHabits(context, list),
            onSkipBlank: () => setState(() => _skippedOnboarding = true),
          );
        }

        final selected = hc.selectedDate;
        final isToday =
            HappitsDateUtils.isSameDay(selected, HappitsDateUtils.today());
        final scheduled = hc.scheduledHabitsFor(selected);
        final doneCount = hc.completedCountForDate(selected);
        final ratio = hc.completionRatioForDate(selected);
        final visible = _hideDone
            ? scheduled
                .where((h) => !hc.isCompletedOn(h, selected))
                .toList(growable: false)
            : scheduled;

        return RefreshIndicator(
          onRefresh: hc.loadAll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isToday
                                      ? 'Hi, ${user?.greetingName ?? 'there'}.'
                                      : HappitsDateUtils.formatHeaderDate(
                                          selected,
                                        ),
                                  style: textTheme.headlineMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isToday
                                      ? HappitsDateUtils.formatHeaderDate(
                                          selected,
                                        )
                                      : 'Viewing another day',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (!isToday)
                            TextButton(
                              onPressed: () =>
                                  hc.selectDate(HappitsDateUtils.today()),
                              child: const Text('Today'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      WeekStrip(
                        selectedDate: selected,
                        onSelectDate: hc.selectDate,
                        completionRatioFor: hc.completionRatioForDate,
                      ),
                      const SizedBox(height: 16),
                      if (hc.pendingSyncCount > 0) ...[
                        _PendingSyncBanner(
                          count: hc.pendingSyncCount,
                          syncing: hc.isSyncing,
                          onSyncNow: () => hc.syncPendingChanges(),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (hc.error != null) ...[
                        _ErrorRetryCard(
                          message: hc.error!,
                          onRetry: () => hc.loadAll(userId: user?.id),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (hc.hasLoaded) ...[
                        _MascotProgressBanner(
                          completed: doneCount,
                          total: scheduled.length,
                          ratio: ratio,
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'My habits',
                                style: textTheme.headlineSmall,
                              ),
                            ),
                            if (doneCount > 0) ...[
                              TextButton(
                                onPressed: () =>
                                    setState(() => _hideDone = !_hideDone),
                                style: TextButton.styleFrom(
                                  foregroundColor: colors.inkMuted,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                child: Text(
                                  _hideDone ? 'Show done' : 'Hide done',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            Semantics(
                              button: true,
                              label: 'Add habit',
                              child: PebbleTapScale(
                                pressedScale: 0.90,
                                haptic: true,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const [
                                              Color(0xFF7269F7),
                                              Color(0xFFA59EFF),
                                            ]
                                          : const [
                                              Color(0xFF1E1B3A),
                                              Color(0xFF5E54E8),
                                            ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppPalette.blossomDeep
                                            .withValues(alpha: 0.30),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    type: MaterialType.transparency,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: () => widget.onCreateHabit(),
                                      customBorder: const CircleBorder(),
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(
                                          Icons.add_rounded,
                                          size: 22,
                                          color: Theme.of(context)
                                                      .brightness ==
                                                  Brightness.dark
                                              ? AppPalette.darkCanvas
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
              if (hc.isLoading && !hc.hasLoaded)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 128),
                  sliver: SliverToBoxAdapter(child: _LoadingSkeletonList()),
                )
              else if (scheduled.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 128),
                  sliver: SliverToBoxAdapter(
                    child: BotanicalCard(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Icon(
                            Icons.spa_outlined,
                            size: 30,
                            color: colors.inkMuted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            hc.activeHabits.isEmpty
                                ? 'Your day is open'
                                : 'Nothing scheduled today',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap the + button above to add a small habit you want to build.',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (visible.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 128),
                  sliver: SliverToBoxAdapter(
                    child: BotanicalCard(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 30,
                            color: AppPalette.sageAccent,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'All done for today',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Every scheduled habit is checked off.',
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 128),
                  sliver: SliverList.separated(
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final habit = visible[index];
                      final count = hc.countFor(habit.id, selected);
                      final streak = hc.statsFor(habit).currentStreak;
                      return HabitTile(
                        habit: habit,
                        completedCount: count,
                        currentStreak: streak,
                        onStep: () => _handleStepHabit(context, habit),
                        onTap: () => _handleEditHabit(context, habit),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Soft Lavender Cloud daily progress banner featuring the interactive
/// Zen Stacked Pebbles animation and shimmering progress bar.
class _MascotProgressBanner extends StatelessWidget {
  const _MascotProgressBanner({
    required this.completed,
    required this.total,
    required this.ratio,
  });

  final int completed;
  final int total;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;
    final pct = (ratio * 100).round();
    final allDone = total > 0 && completed == total;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = allDone ? colors.sageInk : colors.blossomInk;
    final gradientColors = allDone
        ? (isDark
            ? const [Color(0xFF1A3A35), Color(0xFF14262B)]
            : const [Color(0xFFE6FAF3), Color(0xFFD2F3E8)])
        : (isDark
            ? const [Color(0xFF2E2A5E), Color(0xFF1D1B3B)]
            : const [Color(0xFFF3F1FE), Color(0xFFE4E0FC)]);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: (isDark ? accentColor : colors.border)
              .withValues(alpha: isDark ? 0.28 : 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 126, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily progress',
                  style: textTheme.titleSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  total == 0
                      ? 'Ready to begin'
                      : allDone
                          ? 'All $total done'
                          : '$completed of $total done',
                  style: textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                ShimmerProgressBar(
                  ratio: ratio,
                  color: accentColor,
                  trackColor: Colors.white.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.16
                        : 0.92,
                  ),
                  height: 8,
                ),
                const SizedBox(height: 8),
                Text(
                  total == 0 ? 'Add your first habit below' : '$pct% complete',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.ink.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 10,
            bottom: 4,
            top: 4,
            width: 108,
            child: IgnorePointer(
              child: AnimatedPebbleProgressCairn(
                ratio: ratio,
                allDone: allDone,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingSkeletonList extends StatelessWidget {
  const _LoadingSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SkeletonBox(height: 126, radius: 26),
        const SizedBox(height: 22),
        for (var i = 0; i < 4; i++) ...[
          const ShimmerHabitCard(),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _PendingSyncBanner extends StatelessWidget {
  const _PendingSyncBanner({
    required this.count,
    required this.syncing,
    required this.onSyncNow,
  });

  final int count;
  final bool syncing;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    return BotanicalCard(
      borderRadius: 16,
      color: colors.surfaceMuted,
      borderColor: colors.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.cloud_upload_outlined, size: 18, color: colors.inkMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count ${count == 1 ? 'change' : 'changes'} saved locally — syncs when Wi-Fi returns',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.ink, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: syncing ? null : onSyncNow,
            child: Text(syncing ? 'Syncing…' : 'Sync'),
          ),
        ],
      ),
    );
  }
}

class _ErrorRetryCard extends StatelessWidget {
  const _ErrorRetryCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final errorColor = Theme.of(context).colorScheme.error;

    return BotanicalCard(
      borderRadius: 18,
      color: colors.blossomWash,
      borderColor: errorColor.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: errorColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.ink),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
