import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';

/// Brushed titanium shimmer skeleton block (Titanium Obsidian / Brushed Silver).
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
      duration: const Duration(milliseconds: 1400),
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

    final base = colors.surface;
    final highlight = isDark
        ? const Color(0xFF262A34)
        : const Color(0xFFE8ECF2);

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
              begin: Alignment(slide - 0.65, -0.25),
              end: Alignment(slide + 0.65, 0.25),
              colors: [base, highlight, base],
              stops: const [0.15, 0.5, 0.85],
            ),
          ),
        );
      },
    );
  }
}

class ShimmerHabitCard extends StatelessWidget {
  const ShimmerHabitCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 148, height: 15, radius: 7),
                SizedBox(height: 8),
                SkeletonBox(width: 86, height: 11, radius: 5),
              ],
            ),
          ),
          SizedBox(width: 12),
          SkeletonBox(width: 26, height: 26, radius: 13),
        ],
      ),
    );
  }
}

class ShimmerProgressBar extends StatelessWidget {
  const ShimmerProgressBar({
    super.key,
    required this.ratio,
    required this.color,
    required this.trackColor,
    this.height = 6,
  });

  final double ratio;
  final Color color;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final clamped = ratio.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped,
          child: AnimatedContainer(
            duration: disableMotion
                ? Duration.zero
                : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        ),
      ),
    );
  }
}
