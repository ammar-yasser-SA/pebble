import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
  final ScrollController _scrollCtrl = ScrollController();
  bool _skippedOnboarding = false;
  bool _hideDone = false;
  bool _weekExpanded = false;
  int _mergeTrigger = 0;
  String? _celebratedDateKey;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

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
    final hc = widget.habitController;
    final selected = hc.selectedDate;
    final beforeCount = hc.countFor(habit.id, selected);
    final scheduledBefore = hc.scheduledHabitsFor(selected);
    final wasAllDone = scheduledBefore.isNotEmpty &&
        hc.completedCountForDate(selected) == scheduledBefore.length;

    if (beforeCount < habit.targetCount) {
      setState(() => _mergeTrigger++);
    }

    final error = await hc.stepHabit(habit, userId: userId);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    if (!context.mounted) return;
    final scheduledAfter = hc.scheduledHabitsFor(selected);
    final isNowAllDone = scheduledAfter.isNotEmpty &&
        hc.completedCountForDate(selected) == scheduledAfter.length;
    final dayKey = HappitsDateUtils.toIsoDate(selected);

    if (!wasAllDone && isNowAllDone && _celebratedDateKey != dayKey) {
      _celebratedDateKey = dayKey;
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!context.mounted) return;
      await _showCompletionRitual(context, scheduledAfter.length);
    }
  }

  Future<void> _showCompletionRitual(BuildContext context, int total) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.canvas,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AnimatedPebbleCairn(size: 164),
              const SizedBox(height: 14),
              Text(
                'Full luster.',
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                total == 1
                    ? 'Your daily habit is locked in.'
                    : 'All $total habits merged for today.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              PebbleGradientButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done for today'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleAddOnboardingHabits(
    BuildContext context,
    List<HabitDraft> drafts,
  ) async {
    final userId = widget.authController.user?.id;
    if (userId == null) return;
    await widget.habitController.createHabitsBatchOptimistic(
      drafts,
      userId: userId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // Inside Scaffold(extendBody: true), bottomInset already includes GlassTabBar height (~78dp + gesture bar).
    // Add only a crisp 14dp breathing gap above the floating glass dock without double-counting it.
    final dockClearance =
        (bottomInset >= 64.0 ? bottomInset : bottomInset + 78.0) + 14.0;

    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.authController, widget.habitController]),
      builder: (context, _) {
        final user = widget.authController.user;
        final hc = widget.habitController;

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
        final today = HappitsDateUtils.today();
        final isToday = HappitsDateUtils.isSameDay(selected, today);
        final scheduled = hc.scheduledHabitsFor(selected);
        final doneCount = hc.completedCountForDate(selected);
        final ratio = hc.completionRatioForDate(selected);
        final allDone = scheduled.isNotEmpty && doneCount == scheduled.length;
        final visible = _hideDone
            ? scheduled
                .where((h) => !hc.isCompletedOn(h, selected))
                .toList(growable: false)
            : scheduled;
        final shortDate = DateFormat('EEE, MMM d').format(selected);

        // Live 7-day consistency & top active streak for the 3 glass pills
        var weekPlanned = 0;
        var weekDone = 0;
        for (var i = 0; i < 7; i++) {
          final d = today.subtract(Duration(days: i));
          weekPlanned += hc.scheduledHabitsFor(d).length;
          weekDone += hc.completedCountForDate(d);
        }
        final weekRatio = weekPlanned == 0 ? 0.0 : weekDone / weekPlanned;
        var topStreak = 0;
        for (final h in hc.activeHabits) {
          final st = hc.statsFor(h).currentStreak;
          if (st > topStreak) topStreak = st;
        }
        final heroScore = scheduled.isEmpty
            ? 0
            : ((ratio * 0.65 + weekRatio * 0.35) * 100).round().clamp(0, 100);

        return Column(
          children: [
            // Pinned sleek studio header (Pebble. + Fri, Dec 18 on top-left, small '+' on top-right)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Pebble',
                                    style: textTheme.displaySmall?.copyWith(
                                      fontSize: 25,
                                      letterSpacing: -0.7,
                                      height: 1.08,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '.',
                                    style: textTheme.displaySmall?.copyWith(
                                      fontSize: 25,
                                      color: colors.accent,
                                      height: 1.08,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 1),
                            Semantics(
                              button: true,
                              label: _weekExpanded
                                  ? 'Hide week calendar'
                                  : 'Show week calendar',
                              child: InkWell(
                                onTap: () => setState(
                                  () => _weekExpanded = !_weekExpanded,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        shortDate,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: isToday
                                              ? colors.inkMuted
                                              : colors.accent,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      AnimatedRotation(
                                        turns: _weekExpanded ? 0.5 : 0.0,
                                        duration: disableMotion
                                            ? Duration.zero
                                            : const Duration(milliseconds: 200),
                                        child: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 16,
                                          color: isToday
                                              ? colors.inkMuted
                                              : colors.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (doneCount > 0) ...[
                        TextButton(
                          onPressed: () =>
                              setState(() => _hideDone = !_hideDone),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 30),
                          ),
                          child: Text(
                            _hideDone ? 'Show done' : 'Hide done',
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: colors.inkMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Semantics(
                        button: true,
                        label: 'Add habit',
                        child: PebbleTapScale(
                          pressedScale: 0.88,
                          haptic: true,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        Colors.white.withValues(alpha: 0.14),
                                        const Color(0xFF171B24)
                                            .withValues(alpha: 0.72),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.88),
                                        const Color(0xFFE9EEF6)
                                            .withValues(alpha: 0.78),
                                      ],
                              ),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : Colors.white.withValues(alpha: 0.92),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.35 : 0.08,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              type: MaterialType.transparency,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                onTap: () => widget.onCreateHabit(),
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: colors.ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: disableMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: _weekExpanded
                        ? Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              children: [
                                WeekStrip(
                                  selectedDate: selected,
                                  onSelectDate: hc.selectDate,
                                  completionRatioFor: hc.completionRatioForDate,
                                ),
                                if (!isToday)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () {
                                        hc.selectDate(today);
                                        setState(() => _weekExpanded = false);
                                      },
                                      child: Text(
                                        'Back to today',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colors.accent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),

            // Layered Hero Stage + Glass Task Sheet anchored right above the bottom bar
            // for <= 2 tasks (giving the liquid mercury orb the full upper half of the screen),
            // rising task-by-task over the orb when > 2 tasks!
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stageHeight = constraints.maxHeight;
                  const scoreAndPillsHeight = 128.0;
                  final tasksHeight = scheduled.isEmpty || visible.isEmpty
                      ? 112.0
                      : visible.length * 60.0 + (visible.length - 1) * 8.0;
                  final lowerContentHeight = scoreAndPillsHeight + tasksHeight;

                  // Resting hero stage sized for 2 tasks sitting right above the bottom bar
                  final maxOrb = (stageHeight * 0.58).clamp(180.0, 520.0);
                  final minOrb = maxOrb < 250.0 ? maxOrb : 250.0;
                  final baseOrbHeight =
                      (stageHeight - dockClearance - (scoreAndPillsHeight + 128.0))
                          .clamp(minOrb, maxOrb);

                  // Push tasks right down above the bottom bar for <= 2 tasks,
                  // and step smoothly upward over the orb for every task beyond 2.
                  final maxSpacer = (stageHeight * 0.62).clamp(180.0, 560.0);
                  final targetTopSpacer =
                      (stageHeight - dockClearance - lowerContentHeight)
                          .clamp(132.0, maxSpacer);

                  // Let the orb fill the full upper stage when <= 2 tasks;
                  // stay rock-steady at baseOrbHeight while > 2 tasks rise over it.
                  final orbStageHeight = visible.length <= 2
                      ? targetTopSpacer.clamp(baseOrbHeight, maxSpacer)
                      : baseOrbHeight;

                  return Stack(
                    children: [
                      if (hc.hasLoaded)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: orbStageHeight,
                          child: AnimatedBuilder(
                            animation: _scrollCtrl,
                            builder: (context, child) {
                              final offset = _scrollCtrl.hasClients
                                  ? _scrollCtrl.offset.clamp(0.0, orbStageHeight)
                                  : 0.0;
                              final fade =
                                  (1.0 - (offset / (orbStageHeight * 0.95)))
                                      .clamp(0.18, 1.0);
                              final parallax = -offset * 0.24;
                              return Transform.translate(
                                offset: Offset(0, parallax),
                                child: Opacity(opacity: fade, child: child),
                              );
                            },
                            child: AnimatedPebbleProgressCairn(
                              ratio: ratio,
                              allDone: allDone,
                              completedCount: doneCount,
                              mergeTrigger: _mergeTrigger,
                              size: orbStageHeight,
                            ),
                          ),
                        ),
                      RefreshIndicator(
                        color: colors.accent,
                        onRefresh: hc.loadAll,
                        child: CustomScrollView(
                          controller: _scrollCtrl,
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            if (hc.error != null)
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                                sliver: SliverToBoxAdapter(
                                  child: _ErrorNotice(
                                    message: hc.error!,
                                    onRetry: () => hc.loadAll(userId: user?.id),
                                  ),
                                ),
                              ),
                            if (hc.isLoading && !hc.hasLoaded)
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  22,
                                  24,
                                  22,
                                  dockClearance,
                                ),
                                sliver: const SliverToBoxAdapter(
                                  child: _LoadingSkeletonList(),
                                ),
                              )
                            else if (hc.hasLoaded) ...[
                              // Dynamic spacer over the orb: anchors <= 2 tasks right above
                              // the bottom bar, and steps upward per extra task when > 2!
                              SliverToBoxAdapter(
                                child: AnimatedContainer(
                                  duration: disableMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                  height: targetTopSpacer,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onTap: () => setState(() => _mergeTrigger++),
                                  ),
                                ),
                              ),
                              // Score + tightly spaced 3 frosted-glass pills (8dp gaps, matching reference!)
                              SliverPadding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                sliver: SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Center(
                                        child: TweenAnimationBuilder<int>(
                                          tween: IntTween(
                                            begin: heroScore,
                                            end: heroScore,
                                          ),
                                          duration: disableMotion
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 420),
                                          builder: (context, val, _) => Row(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Text(
                                                '$val',
                                                style: textTheme.displayLarge
                                                    ?.copyWith(fontSize: 44),
                                              ),
                                              if (doneCount > 0) ...[
                                                const SizedBox(width: 4),
                                                Transform.translate(
                                                  offset: const Offset(0, 2),
                                                  child: Icon(
                                                    Icons.arrow_drop_up_rounded,
                                                    size: 26,
                                                    color: colors.accent,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _MetricGlassPill(
                                              value:
                                                  '$doneCount/${scheduled.length}',
                                              label: isToday ? 'Today' : 'Day',
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: _MetricGlassPill(
                                              value: '${topStreak}d',
                                              label: 'Streak',
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: _MetricGlassPill(
                                              value:
                                                  '${(weekRatio * 100).round()}%',
                                              label: 'Week',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  ),
                                ),
                              ),
                              if (scheduled.isEmpty)
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    dockClearance,
                                  ),
                                  sliver: SliverToBoxAdapter(
                                    child: BotanicalCard(
                                      padding: const EdgeInsets.all(18),
                                      child: Column(
                                        children: [
                                          Text(
                                            hc.activeHabits.isEmpty
                                                ? 'No habits yet'
                                                : 'Nothing scheduled today',
                                            style: textTheme.titleMedium,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Add your first habit and watch liquid titanium merge with every check-in.',
                                            style: textTheme.bodyMedium,
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 14),
                                          OutlinedButton(
                                            onPressed: () =>
                                                widget.onCreateHabit(),
                                            child: const Text('Add a habit'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              else if (visible.isEmpty)
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    dockClearance,
                                  ),
                                  sliver: SliverToBoxAdapter(
                                    child: BotanicalCard(
                                      padding: const EdgeInsets.all(18),
                                      child: Text(
                                        'Full luster. Every habit is complete for today.',
                                        style: textTheme.bodyMedium
                                            ?.copyWith(color: colors.ink),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    dockClearance,
                                  ),
                                  sliver: SliverList.separated(
                                    itemCount: visible.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      final habit = visible[index];
                                      final count =
                                          hc.countFor(habit.id, selected);
                                      final streak =
                                          hc.statsFor(habit).currentStreak;
                                      return HabitTile(
                                        habit: habit,
                                        completedCount: count,
                                        currentStreak: streak,
                                        onStep: () =>
                                            _handleStepHabit(context, habit),
                                        onTap: () =>
                                            _handleEditHabit(context, habit),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricGlassPill extends StatelessWidget {
  const _MetricGlassPill({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BotanicalCard(
      borderRadius: 15,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(fontSize: 11.5),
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
    return const Column(
      children: [
        Center(child: SkeletonBox(width: 190, height: 190, radius: 95)),
        SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: SkeletonBox(height: 58, radius: 15)),
            SizedBox(width: 8),
            Expanded(child: SkeletonBox(height: 58, radius: 15)),
            SizedBox(width: 8),
            Expanded(child: SkeletonBox(height: 58, radius: 15)),
          ],
        ),
        SizedBox(height: 10),
        ShimmerHabitCard(),
        SizedBox(height: 8),
        ShimmerHabitCard(),
      ],
    );
  }
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({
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
      borderColor: errorColor.withValues(alpha: 0.45),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 18, color: errorColor),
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
