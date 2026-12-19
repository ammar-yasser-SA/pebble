import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import 'pebble_artwork.dart';

/// Clean architectural wordmark (`Pebble.`) with subtle chrome-blue accent dot.
class HappitsWordmark extends StatelessWidget {
  const HappitsWordmark({super.key, this.fontSize = 30});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.happitsColors;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Pebble',
            style: textTheme.displaySmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.9,
              color: colors.ink,
            ),
          ),
          TextSpan(
            text: '.',
            style: textTheme.displaySmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: colors.accent,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Hero stage presenting the floating 3D liquid titanium mercury orb.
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
    final orbSize = (height * 1.02).clamp(158.0, 240.0);

    return SizedBox(
      width: double.infinity,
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
              child: AnimatedPebbleCairn(size: orbSize),
            ),
          ),
        ],
      ),
    );
  }
}

class MascotHeader extends StatelessWidget {
  const MascotHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageHeight = 168,
  });

  final String title;
  final String subtitle;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        SizedBox(
          height: imageHeight,
          child: Center(
            child: AnimatedPebbleCairn(
              size: (imageHeight * 0.92).clamp(124.0, 172.0),
            ),
          ),
        ),
        const SizedBox(height: 16),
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
