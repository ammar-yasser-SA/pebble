import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';

/// Smooth diagonal sweeping shimmer skeleton block (Lavender Cloud / Midnight Indigo)
/// that gracefully falls back to a calm static surface when reduced motion is active.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = 12,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    if (disableMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      );
    }

    final base = colors.surfaceMuted;
    final highlight = isDark
        ? Color.lerp(colors.surfaceMuted, AppPalette.darkBlossomAccent, 0.24)!
        : Color.lerp(Colors.white, AppPalette.lightBlossomWash, 0.25)!;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = -1.4 + _controller.value * 2.8;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.65, -0.35),
              end: Alignment(slide + 0.65, 0.35),
              colors: [base, highlight, base],
              stops: const [0.15, 0.5, 0.85],
            ),
          ),
        );
      },
    );
  }
}

/// Reusable shimmer card matching a Pebble habit row (icon badge + 2 text lines + check circle).
class ShimmerHabitCard extends StatelessWidget {
  const ShimmerHabitCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 44, height: 44, radius: 14),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 145, height: 15, radius: 8),
                SizedBox(height: 8),
                SkeletonBox(width: 96, height: 11, radius: 6),
              ],
            ),
          ),
          SizedBox(width: 12),
          SkeletonBox(width: 34, height: 34, radius: 17),
        ],
      ),
    );
  }
}

/// Reusable sweeping shimmer accent overlay for live progress bars or active highlights.
class ShimmerProgressBar extends StatefulWidget {
  const ShimmerProgressBar({
    super.key,
    required this.ratio,
    required this.color,
    required this.trackColor,
    this.height = 8,
  });

  final double ratio;
  final Color color;
  final Color trackColor;
  final double height;

  @override
  State<ShimmerProgressBar> createState() => _ShimmerProgressBarState();
}

class _ShimmerProgressBarState extends State<ShimmerProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final clamped = widget.ratio.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.height / 2),
      child: Container(
        height: widget.height,
        width: double.infinity,
        color: widget.trackColor,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped,
          child: AnimatedContainer(
            duration: disableMotion
                ? Duration.zero
                : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(widget.height / 2),
            ),
            child: disableMotion || clamped <= 0.01
                ? null
                : AnimatedBuilder(
                    animation: _ctrl,
                    builder: (context, _) {
                      final slide = -1.6 + _ctrl.value * 3.2;
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(slide - 0.5, 0),
                            end: Alignment(slide + 0.5, 0),
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0.34),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
