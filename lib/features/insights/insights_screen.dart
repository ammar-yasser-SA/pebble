import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_palette.dart';
import '../../core/utils/date_utils.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/skeleton_box.dart';
import '../../state/app_controllers.dart';

enum _InsightsWindow { days7, days30 }

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({
    super.key,
    required this.habitController,
    this.onOpenDay,
  });

  final HabitController habitController;
  final ValueChanged<DateTime>? onOpenDay;

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  _InsightsWindow _window = _InsightsWindow.days7;
  late DateTime _visibleMonth;
  late DateTime _selectedCalendarDay;

  @override
  void initState() {
    super.initState();
    final today = HappitsDateUtils.today();
    _visibleMonth = DateTime(today.year, today.month);
    _selectedCalendarDay = today;
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.happitsColors;
    final brightness = Theme.of(context).brightness;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: widget.habitController,
      builder: (context, _) {
        final hc = widget.habitController;
        final active = hc.activeHabits;
        final today = HappitsDateUtils.today();

        if (hc.isLoading && !hc.hasLoaded) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 128),
            children: const [
              SkeletonBox(width: 130, height: 32, radius: 10),
              SizedBox(height: 16),
              Row(
                children: [
                  SkeletonBox(width: 112, height: 38, radius: 19),
                  SizedBox(width: 10),
                  SkeletonBox(width: 118, height: 38, radius: 19),
                ],
              ),
              SizedBox(height: 18),
              SkeletonBox(height: 230, radius: 26),
              SizedBox(height: 22),
              SkeletonBox(width: 110, height: 24, radius: 8),
              SizedBox(height: 12),
              SkeletonBox(height: 270, radius: 26),
            ],
          );
        }

        if (active.isEmpty) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 128),
            children: [
              Text('Insights', style: textTheme.headlineMedium),
              const SizedBox(height: 16),
              BotanicalCard(
                borderRadius: 24,
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your trends appear here',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add a habit and check in today to unlock your completion bar chart and monthly calendar.',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        // Compute planned vs completed for the active window (7d or 30d).
        final windowDays = _window == _InsightsWindow.days7 ? 7 : 30;
        var totalPlanned = 0;
        var totalCompleted = 0;
        for (var i = 0; i < windowDays; i++) {
          final d = today.subtract(Duration(days: i));
          final scheduled = hc.scheduledHabitsFor(d);
          totalPlanned += scheduled.length;
          totalCompleted += hc.completedCountForDate(d);
        }
        final overallRate =
            totalPlanned == 0 ? 0.0 : totalCompleted / totalPlanned;

        // Build bar chart columns: 7 day capsules (Su..Sa ending today) or 4 week capsules.
        final bars = <({String label, double ratio, bool highlight})>[];
        if (_window == _InsightsWindow.days7) {
          for (var i = 6; i >= 0; i--) {
            final d = today.subtract(Duration(days: i));
            final label = DateFormat('E').format(d).substring(0, 2);
            bars.add((
              label: label,
              ratio: hc.completionRatioForDate(d),
              highlight: i == 0,
            ));
          }
        } else {
          for (var w = 3; w >= 0; w--) {
            var wPlanned = 0;
            var wDone = 0;
            for (var dOff = 0; dOff < 7; dOff++) {
              final d = today.subtract(Duration(days: w * 7 + dOff));
              wPlanned += hc.scheduledHabitsFor(d).length;
              wDone += hc.completedCountForDate(d);
            }
            bars.add((
              label: w == 0 ? 'This wk' : '${w}w ago',
              ratio: wPlanned == 0 ? 0.0 : wDone / wPlanned,
              highlight: w == 0,
            ));
          }
        }

        final selectedScheduled = hc.scheduledHabitsFor(_selectedCalendarDay);
        final selectedDone = hc.completedCountForDate(_selectedCalendarDay);

        return RefreshIndicator(
          onRefresh: hc.loadAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 128),
            children: [
              Text('Insights', style: textTheme.headlineMedium),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  _WindowPill(
                    label: 'Last 7 days',
                    selected: _window == _InsightsWindow.days7,
                    primary: primary,
                    onPrimary: onPrimary,
                    colors: colors,
                    onTap: () =>
                        setState(() => _window = _InsightsWindow.days7),
                  ),
                  _WindowPill(
                    label: 'Last 30 days',
                    selected: _window == _InsightsWindow.days30,
                    primary: primary,
                    onPrimary: onPrimary,
                    colors: colors,
                    onTap: () =>
                        setState(() => _window = _InsightsWindow.days30),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              BotanicalCard(
                borderRadius: 26,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Completion rate',
                      style: textTheme.titleSmall
                          ?.copyWith(color: colors.inkMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${(overallRate * 100).round()}%',
                          style: textTheme.displaySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$totalCompleted of $totalPlanned planned',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 136,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < bars.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(
                              child: _CapsuleBar(
                                label: bars[i].label,
                                ratio: bars[i].ratio,
                                highlight: bars[i].highlight,
                                trackColor: colors.surfaceMuted,
                                fillColor: bars[i].highlight
                                    ? colors.blossomInk
                                    : colors.sageInk,
                                labelColor: bars[i].highlight
                                    ? colors.ink
                                    : colors.inkMuted,
                                disableMotion: disableMotion,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Calendar', style: textTheme.headlineSmall),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_visibleMonth),
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _MonthlyCalendarGrid(
                month: _visibleMonth,
                today: today,
                selectedDay: _selectedCalendarDay,
                completionRatioFor: hc.completionRatioForDate,
                onSelectDay: (d) => setState(() => _selectedCalendarDay = d),
              ),
              const SizedBox(height: 14),
              BotanicalCard(
                borderRadius: 20,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            HappitsDateUtils.formatHeaderDate(
                              _selectedCalendarDay,
                            ),
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            selectedScheduled.isEmpty
                                ? 'No habits scheduled'
                                : '$selectedDone of ${selectedScheduled.length} completed',
                            style: textTheme.bodySmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        hc.selectDate(_selectedCalendarDay);
                        widget.onOpenDay?.call(_selectedCalendarDay);
                      },
                      child: const Text('Log day'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text('By habit', style: textTheme.titleLarge),
              const SizedBox(height: 10),
              for (final habit in active) ...[
                Builder(
                  builder: (context) {
                    final stats = hc.statsFor(habit);
                    final tone = AppPalette.toneFor(habit.colorKey, brightness);
                    return BotanicalCard(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: tone.wash,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(habit.icon, size: 20, color: tone.accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  habit.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Streak ${stats.currentStreak}d  ·  Best ${stats.bestStreak}d',
                                  style: textTheme.bodySmall?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${(stats.completionRate30d * 100).round()}%',
                            style: textTheme.titleSmall?.copyWith(
                              color: tone.accent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _WindowPill extends StatelessWidget {
  const _WindowPill({
    required this.label,
    required this.selected,
    required this.primary,
    required this.onPrimary,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color primary;
  final Color onPrimary;
  final HappitsColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? primary : colors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: selected ? primary : colors.border),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: selected ? onPrimary : colors.ink,
              ),
        ),
      ),
    );
  }
}

class _CapsuleBar extends StatelessWidget {
  const _CapsuleBar({
    required this.label,
    required this.ratio,
    required this.highlight,
    required this.trackColor,
    required this.fillColor,
    required this.labelColor,
    required this.disableMotion,
  });

  final String label;
  final double ratio;
  final bool highlight;
  final Color trackColor;
  final Color fillColor;
  final Color labelColor;
  final bool disableMotion;

  @override
  Widget build(BuildContext context) {
    final clamped = ratio.clamp(0.0, 1.0);
    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 36),
            decoration: BoxDecoration(
              color: trackColor.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.antiAlias,
            child: FractionallySizedBox(
              widthFactor: 1.0,
              heightFactor: clamped == 0 ? 0.0 : clamped.clamp(0.12, 1.0),
              child: AnimatedContainer(
                duration: disableMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: labelColor,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _MonthlyCalendarGrid extends StatelessWidget {
  const _MonthlyCalendarGrid({
    required this.month,
    required this.today,
    required this.selectedDay,
    required this.completionRatioFor,
    required this.onSelectDay,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selectedDay;
  final double Function(DateTime date) completionRatioFor;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;
    final scale = AppPalette.heatmapScale(Theme.of(context).brightness);

    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final leadingBlanks = firstDay.weekday - DateTime.monday;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    Color fillFor(DateTime d) {
      if (d.isAfter(today)) return Colors.transparent;
      final r = completionRatioFor(d);
      if (r <= 0) return colors.surfaceMuted.withValues(alpha: 0.45);
      if (r < 0.34) return scale[1];
      if (r < 0.67) return scale[2];
      if (r < 1.0) return scale[3];
      return scale[4];
    }

    return Column(
      children: [
        Row(
          children: [
            for (final label in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.inkMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        for (var r = 0; r < rows; r++) ...[
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final dayNum = r * 7 + c - leadingBlanks + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const SizedBox(height: 44);
                      }
                      final d = DateTime(month.year, month.month, dayNum);
                      final isSelected =
                          HappitsDateUtils.isSameDay(d, selectedDay);
                      final isToday = HappitsDateUtils.isSameDay(d, today);
                      final ratio = d.isAfter(today) ? 0.0 : completionRatioFor(d);
                      final bg = fillFor(d);
                      final highFill = ratio >= 0.67;

                      return Center(
                        child: InkWell(
                          onTap: () => onSelectDay(d),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: bg,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: colors.ink,
                                      width: 1.8,
                                    )
                                  : isToday
                                      ? Border.all(
                                          color: colors.blossomInk
                                              .withValues(alpha: 0.6),
                                          width: 1.4,
                                        )
                                      : null,
                            ),
                            child: Text(
                              '$dayNum',
                              style: textTheme.bodySmall?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                fontWeight: isSelected || isToday
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: highFill
                                    ? (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppPalette.darkCanvas
                                        : Colors.white)
                                    : d.isAfter(today)
                                        ? colors.inkMuted.withValues(alpha: 0.6)
                                        : colors.ink,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}
