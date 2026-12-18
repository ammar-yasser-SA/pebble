import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import 'pebble_artwork.dart';

/// Bold brand wordmark (`Pebble.`) with the signature iris dot.
class HappitsWordmark extends StatelessWidget {
  const HappitsWordmark({super.key, this.fontSize = 32});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.happitsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Pebble',
            style: textTheme.displaySmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.9,
              color: isDark ? colors.ink : AppPalette.forestInk,
            ),
          ),
          TextSpan(
            text: '.',
            style: textTheme.displaySmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: isDark ? colors.blossomAccent : AppPalette.blossomDot,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Hero stage presenting the animated Zen Stacked Pebbles brand mark
/// (matching Splash #1 & launcher icon seamlessly in both Light & Dark mode).
class MascotStage extends StatelessWidget {
  const MascotStage({
    super.key,
    required this.height,
    this.showWordmark = false,
  });

  final double height;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cairnSize = (height * 0.88).clamp(132.0, 240.0);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xFF0E0D1D), colors.canvas]
              : [Colors.white, const Color(0xFFF9F8FE)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showWordmark) ...[
            const SizedBox(height: 16),
            const HappitsWordmark(),
            const SizedBox(height: 6),
          ] else
            const SizedBox(height: 8),
          SizedBox(
            height: height,
            width: double.infinity,
            child: Center(
              child: AnimatedPebbleCairn(
                size: cairnSize,
                showSparkles: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact card-framed Pebble header used on the Supabase setup checklist screen.
class MascotHeader extends StatelessWidget {
  const MascotHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageHeight = 180,
  });

  final String title;
  final String subtitle;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: imageHeight,
            child: Center(
              child: AnimatedPebbleCairn(
                size: (imageHeight * 0.86).clamp(120.0, 172.0),
                showSparkles: true,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Text(
            subtitle,
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
