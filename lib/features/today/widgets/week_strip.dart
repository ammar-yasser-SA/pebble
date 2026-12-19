import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_utils.dart';

/// Quiet 7-day titanium hairline calendar strip.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.selectedDate,
    required this.onSelectDate,
    required this.completionRatioFor,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;
  final double Function(DateTime date) completionRatioFor;

  @override
  Widget build(BuildContext context) {
    final days = HappitsDateUtils.weekDaysFor(selectedDate);
    final today = HappitsDateUtils.today();
    final colors = context.happitsColors;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.border),
          bottom: BorderSide(color: colors.border),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: _DayCell(
                date: days[i],
                isToday: HappitsDateUtils.isSameDay(days[i], today),
                isSelected: HappitsDateUtils.isSameDay(days[i], selectedDate),
                isFuture: days[i].isAfter(today),
                ratio: completionRatioFor(days[i]),
                colors: colors,
                disableMotion: disableMotion,
                onTap: () => onSelectDate(days[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.isFuture,
    required this.ratio,
    required this.colors,
    required this.disableMotion,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final bool isFuture;
  final double ratio;
  final HappitsColors colors;
  final bool disableMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color dotColor = ratio >= 1.0
        ? colors.accent
        : ratio > 0
            ? colors.accent.withValues(alpha: 0.45)
            : Colors.transparent;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${HappitsDateUtils.formatHeaderDate(date)}, ${(ratio * 100).round()}% completed',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                HappitsDateUtils.formatShortDay(date).substring(0, 1),
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: isSelected ? colors.ink : colors.inkMuted,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: disableMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? colors.ink : Colors.transparent,
                  shape: BoxShape.circle,
                  border: !isSelected && isToday
                      ? Border.all(color: colors.accent, width: 1.4)
                      : null,
                ),
                child: Text(
                  '${date.day}',
                  style: textTheme.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight:
                        isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (isDark ? AppPalette.darkCanvas : Colors.white)
                        : isFuture
                            ? colors.inkMuted.withValues(alpha: 0.55)
                            : colors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
