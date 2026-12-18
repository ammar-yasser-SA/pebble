import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/utils/date_utils.dart';

/// 7-day interactive calendar strip showing daily completion state dots.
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
    final primary = Theme.of(context).colorScheme.primary;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Row(
      children: [
        for (var i = 0; i < days.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _DayCell(
              date: days[i],
              isToday: HappitsDateUtils.isSameDay(days[i], today),
              isSelected: HappitsDateUtils.isSameDay(days[i], selectedDate),
              isFuture: days[i].isAfter(today),
              ratio: completionRatioFor(days[i]),
              primary: primary,
              colors: colors,
              disableMotion: disableMotion,
              onTap: () => onSelectDate(days[i]),
            ),
          ),
        ],
      ],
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
    required this.primary,
    required this.colors,
    required this.disableMotion,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final bool isFuture;
  final double ratio;
  final Color primary;
  final HappitsColors colors;
  final bool disableMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    final Color bg = isSelected
        ? primary
        : isToday
            ? colors.sageWash
            : colors.surface;
    final Color border = isSelected
        ? primary
        : isToday
            ? primary.withValues(alpha: 0.45)
            : colors.border;

    Color dotColor;
    if (ratio >= 1.0) {
      dotColor = isSelected ? onPrimary : primary;
    } else if (ratio > 0) {
      dotColor = isSelected ? colors.blossomAccent : colors.blossomInk;
    } else {
      dotColor = Colors.transparent;
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${HappitsDateUtils.formatHeaderDate(date)}, ${(ratio * 100).round()}% completed',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: disableMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  HappitsDateUtils.formatShortDay(date).substring(0, 1),
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? onPrimary.withValues(alpha: 0.82)
                        : colors.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${date.day}',
                  style: textTheme.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? onPrimary
                        : isFuture
                            ? colors.inkMuted
                            : colors.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
