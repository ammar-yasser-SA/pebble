import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import 'pebble_motion.dart';

/// Modern frosted-sheen surface card with subtle Light/Dark gradient depth,
/// crisp hairline border, and tactile press-scale when interactive.
class BotanicalCard extends StatelessWidget {
  const BotanicalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.borderRadius = 16,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final gradient = color != null
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF222042).withValues(alpha: 0.94),
                    const Color(0xFF181730).withValues(alpha: 0.96),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.98),
                    const Color(0xFFFBF9FE).withValues(alpha: 0.96),
                  ],
          );

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.09)
                  : colors.border.withValues(alpha: 0.9)),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF4A42B5))
                .withValues(alpha: isDark ? 0.24 : 0.045),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );

    if (onTap == null) return card;
    return PebbleTapScale(
      pressedScale: 0.982,
      child: card,
    );
  }
}
