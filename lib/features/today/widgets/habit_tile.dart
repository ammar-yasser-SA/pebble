import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_palette.dart';
import '../../../data/models/habit.dart';
import '../../../shared/widgets/botanical_card.dart';

/// Compact frosted titanium-glass habit row matching the reference crop:
/// tight padding, crisp title on left, clean borderless chrome-blue ✓ (done)
/// or subtle ○ ring (pending) on the right.
class HabitTile extends StatefulWidget {
  const HabitTile({
    super.key,
    required this.habit,
    required this.completedCount,
    required this.currentStreak,
    required this.onStep,
    required this.onTap,
  });

  final Habit habit;
  final int completedCount;
  final int currentStreak;
  final VoidCallback onStep;
  final VoidCallback onTap;

  @override
  State<HabitTile> createState() => _HabitTileState();
}

class _HabitTileState extends State<HabitTile> {
  bool _pressed = false;

  void _handleStep() {
    HapticFeedback.lightImpact();
    widget.onStep();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final isDone = widget.completedCount >= widget.habit.targetCount;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final textTheme = Theme.of(context).textTheme;

    final subtitleParts = <String>[];
    if (widget.habit.targetCount > 1) {
      subtitleParts.add('${widget.completedCount} / ${widget.habit.targetCount}');
    }
    if (widget.habit.description.isNotEmpty) {
      subtitleParts.add(widget.habit.description);
    }
    if (widget.habit.reminderTime != null) {
      subtitleParts.add(widget.habit.reminderTime!);
    }
    if (widget.currentStreak > 0) {
      subtitleParts.add('${widget.currentStreak}d');
    }

    return BotanicalCard(
      onTap: widget.onTap,
      borderRadius: 15,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    color: colors.ink,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            checked: isDone,
            label: isDone
                ? 'Undo ${widget.habit.title}'
                : 'Complete ${widget.habit.title}',
            child: GestureDetector(
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) {
                setState(() => _pressed = false);
                _handleStep();
              },
              onTapCancel: () => setState(() => _pressed = false),
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: AnimatedScale(
                    scale: (!disableMotion && _pressed) ? 0.82 : 1.0,
                    duration: disableMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    curve: Curves.easeOutCubic,
                    child: isDone
                        ? Icon(
                            Icons.check_rounded,
                            size: 21,
                            color: colors.accent,
                          )
                        : Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: widget.habit.targetCount > 1 &&
                                        widget.completedCount > 0
                                    ? colors.accent
                                    : colors.inkMuted.withValues(alpha: 0.48),
                                width: 1.4,
                              ),
                            ),
                            child: widget.habit.targetCount > 1
                                ? Icon(
                                    Icons.add_rounded,
                                    size: 14,
                                    color: colors.inkMuted,
                                  )
                                : null,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
