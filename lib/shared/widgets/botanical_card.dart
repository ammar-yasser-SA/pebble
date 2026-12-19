import 'dart:ui';

import 'package:flutter/material.dart';

import 'pebble_motion.dart';

/// True frosted titanium glass card (`BackdropFilter` blur + translucent specular
/// sheen gradient + bright hairline glass rim + soft floating shadow).
/// Powers Today's 3 metric pills (`Today · Streak · Week`), Habit rows, Insights & Profile.
class BotanicalCard extends StatelessWidget {
  const BotanicalCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.borderRadius = 18,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final glassGradient = color != null
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    Colors.white.withValues(alpha: 0.12),
                    const Color(0xFF1A202C).withValues(alpha: 0.54),
                    const Color(0xFF0F131B).withValues(alpha: 0.66),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.78),
                    Colors.white.withValues(alpha: 0.48),
                    const Color(0xFFEBF0F8).withValues(alpha: 0.56),
                  ],
            stops: const [0.0, 0.45, 1.0],
          );

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF2B3B54))
                .withValues(alpha: isDark ? 0.40 : 0.085),
            blurRadius: isDark ? 20 : 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              gradient: glassGradient,
              borderRadius: radius,
              border: Border.all(
                color: borderColor ??
                    (isDark
                        ? Colors.white.withValues(alpha: 0.16)
                        : Colors.white.withValues(alpha: 0.88)),
                width: 1.15,
              ),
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
          ),
        ),
      ),
    );

    if (onTap == null) return card;
    return PebbleTapScale(
      pressedScale: 0.984,
      child: card,
    );
  }
}
