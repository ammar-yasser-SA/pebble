import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';

/// Bold lowercase brand wordmark (`happits.`) with a blossom-coral accent dot.
class HappitsWordmark extends StatelessWidget {
  const HappitsWordmark({super.key, this.fontSize = 30});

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
            text: 'happits',
            style: textTheme.displaySmall?.copyWith(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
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

/// Studio stage presenting the compressed animated WebP mascot.
/// In light mode it blends full-bleed on pure white; in dark mode it rests inside a
/// dark-friendly framed studio card on Warm Obsidian so there is no blinding white blast.
class MascotStage extends StatefulWidget {
  const MascotStage({
    super.key,
    required this.height,
    this.showWordmark = false,
  });

  final double height;
  final bool showWordmark;

  @override
  State<MascotStage> createState() => _MascotStageState();
}

class _MascotStageState extends State<MascotStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathCtrl;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    if (disableMotion) {
      _breathCtrl.stop();
    } else if (!_breathCtrl.isAnimating) {
      _breathCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final assetPath = disableMotion
        ? 'assets/images/mascot_static.webp'
        : 'assets/images/mascot_animated.webp';

    final image = Image.asset(
      assetPath,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      gaplessPlayback: true,
    );

    final animatedMascot = Semantics(
      label: 'Animated Happits mascot typing and looking at the camera',
      image: true,
      child: disableMotion
          ? image
          : AnimatedBuilder(
              animation: _breathCtrl,
              child: image,
              builder: (context, child) {
                final dy = math.sin(_breathCtrl.value * 2 * math.pi) * 1.4;
                return Transform.translate(offset: Offset(0, dy), child: child);
              },
            ),
    );

    return Container(
      width: double.infinity,
      color: isDark ? colors.canvas : Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showWordmark) ...[
            const SizedBox(height: 16),
            const HappitsWordmark(),
            const SizedBox(height: 10),
          ] else
            const SizedBox(height: 10),
          if (isDark)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
              child: Container(
                height: widget.height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: colors.border, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: animatedMascot,
              ),
            )
          else
            SizedBox(
              height: widget.height,
              width: double.infinity,
              child: animatedMascot,
            ),
        ],
      ),
    );
  }
}

/// Compact card-framed mascot header used on the Supabase setup checklist screen.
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: imageHeight,
            child: Image.asset(
              MediaQuery.disableAnimationsOf(context)
                  ? 'assets/images/mascot_static.webp'
                  : 'assets/images/mascot_animated.webp',
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              gaplessPlayback: true,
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
