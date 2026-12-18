import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_palette.dart';
import '../../../data/models/habit.dart';
import '../../../shared/widgets/botanical_card.dart';

/// Tactile habit pill-card matching the warm rounded reference aesthetic:
/// pastel icon tile on left, clean title & cue in center, circular check/+ action on right.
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
    final brightness = Theme.of(context).brightness;
    final tone = AppPalette.toneFor(widget.habit.colorKey, brightness);
    final isDone = widget.completedCount >= widget.habit.targetCount;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final textTheme = Theme.of(context).textTheme;

    final subtitleParts = <String>[];
    if (widget.habit.targetCount > 1) {
      subtitleParts.add('${widget.completedCount} / ${widget.habit.targetCount}');
    }
    if (widget.habit.description.isNotEmpty) {
      subtitleParts.add(widget.habit.description);
    } else if (widget.habit.targetCount == 1) {
      subtitleParts.add(widget.habit.scheduleSummary);
    }
    if (widget.habit.reminderTime != null) {
      subtitleParts.add(widget.habit.reminderTime!);
    }
    if (widget.currentStreak > 0) {
      subtitleParts.add('${widget.currentStreak}d streak');
    }

    return BotanicalCard(
      onTap: widget.onTap,
      borderRadius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
              widget.habit.icon,
              size: 23,
              color: tone.accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    decorationThickness: 1.8,
                    decorationColor: colors.inkMuted,
                    color: isDone ? colors.inkMuted : colors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join('  ·  '),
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
                width: 48,
                height: 48,
                child: Center(
                  child: AnimatedScale(
                    scale: (!disableMotion && _pressed) ? 0.86 : 1.0,
                    duration: disableMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    curve: Curves.easeOutCubic,
                    child: AnimatedContainer(
                      duration: disableMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: isDone
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color.lerp(tone.accent, Colors.white, 0.16)!,
                                  tone.accent,
                                ],
                              )
                            : null,
                        color: isDone
                            ? null
                            : widget.habit.targetCount > 1
                                ? tone.wash
                                : Colors.transparent,
                        shape: BoxShape.circle,
                        boxShadow: isDone
                            ? [
                                BoxShadow(
                                  color: tone.accent.withValues(alpha: 0.32),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                        border: isDone || widget.habit.targetCount > 1
                            ? null
                            : Border.all(
                                color: colors.border.withValues(alpha: 1.0),
                                width: 1.8,
                              ),
                      ),
                      child: Center(
                        child: isDone
                            ? Icon(
                                Icons.check_rounded,
                                size: 19,
                                color: tone.onAccent,
                              )
                            : widget.habit.targetCount > 1
                                ? Icon(
                                    Icons.add_rounded,
                                    size: 19,
                                    color: tone.accent,
                                  )
                                : const SizedBox.shrink(),
                      ),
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
