import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';

/// Shared CustomPainter for the Pebble. Zen Stacked Pebbles brand mark.
/// Supports staggered entrance offsets, ambient breathing, specular shimmer,
/// leaf sway, and interactive progress activation (0.0 -> 1.0).
class PebbleCairnPainter extends CustomPainter {
  const PebbleCairnPainter({
    required this.isDark,
    this.phase = 0.0,
    this.shimmerProgress = -1.0,
    this.stone1Progress = 1.0,
    this.stone2Progress = 1.0,
    this.stone3Progress = 1.0,
    this.leafProgress = 1.0,
    this.haloScale = 1.0,
    this.showSparkles = false,
  });

  final bool isDark;
  final double phase; // 0..1 continuous ambient wave
  final double shimmerProgress; // -0.5..1.5 diagonal specular sweep (<0 hides)
  final double stone1Progress; // bottom stone 0..1
  final double stone2Progress; // middle stone 0..1
  final double stone3Progress; // top stone 0..1
  final double leafProgress; // mint leaf 0..1
  final double haloScale;
  final bool showSparkles;

  Path _pebblePath(Offset center, double rx, double ry, double angleRad) {
    final path = Path();
    const steps = 48;
    final cosA = math.cos(angleRad);
    final sinA = math.sin(angleRad);
    for (var i = 0; i <= steps; i++) {
      final a = 2 * math.pi * i / steps;
      final rMod = 1.0 +
          0.045 * math.cos(a - 0.6) -
          0.03 * math.sin(2 * a + 0.4) +
          0.018 * math.cos(3 * a);
      final lx = rx * rMod * math.cos(a);
      final ly = ry * rMod * math.sin(a);
      final x = center.dx + lx * cosA - ly * sinA;
      final y = center.dy + lx * sinA + ly * cosA;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  void _drawPebble(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required double angleDeg,
    required Color fill,
    required Color highlight,
    required double opacity,
    required bool ghost,
  }) {
    if (opacity <= 0.01) return;
    final path = _pebblePath(center, rx, ry, angleDeg * math.pi / 180.0);

    if (ghost) {
      final ghostPaint = Paint()
        ..color = fill.withValues(alpha: isDark ? 0.22 : 0.16)
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, ghostPaint);
      final stroke = Paint()
        ..color = fill.withValues(alpha: isDark ? 0.42 : 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawPath(path, stroke);
      return;
    }

    // Soft drop shadow
    canvas.save();
    canvas.translate(0, ry * 0.22);
    canvas.drawPath(
      path,
      Paint()
        ..color = (isDark ? const Color(0xFF060512) : const Color(0xFF1E1B3A))
            .withValues(alpha: (isDark ? 0.42 : 0.18) * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, ry * 0.28),
    );
    canvas.restore();

    // Base smooth stone body with subtle 3D shading gradient
    final rect = Rect.fromCenter(center: center, width: rx * 2.2, height: ry * 2.2);
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(fill, highlight, 0.24)!.withValues(alpha: opacity),
          fill.withValues(alpha: opacity),
          Color.lerp(fill, Colors.black, isDark ? 0.18 : 0.10)!
              .withValues(alpha: opacity),
        ],
      ).createShader(rect);
    canvas.drawPath(path, bodyPaint);

    // Soft upper-left specular highlight clipped to stone
    canvas.save();
    canvas.clipPath(path);
    final hlCenter = Offset(center.dx - rx * 0.22, center.dy - ry * 0.36);
    canvas.drawOval(
      Rect.fromCenter(center: hlCenter, width: rx * 0.95, height: ry * 0.62),
      Paint()
        ..color = highlight.withValues(alpha: 0.40 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, ry * 0.26),
    );

    // Optional diagonal shimmer sheen
    if (shimmerProgress >= -0.3 && shimmerProgress <= 1.3) {
      final sx = center.dx - rx * 1.4 + shimmerProgress * (rx * 2.8);
      final sheenRect = Rect.fromCenter(
        center: Offset(sx, center.dy),
        width: rx * 0.65,
        height: ry * 3.0,
      );
      canvas.drawRect(
        sheenRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: (isDark ? 0.28 : 0.36) * opacity),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(sheenRect),
      );
    }
    canvas.restore();
  }

  void _drawLeaf(Canvas canvas, Offset base, double unit, double swayRad, double scale) {
    if (scale <= 0.01) return;
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate((-36 * math.pi / 180.0) + swayRad);
    canvas.scale(scale, scale);

    final leafH = unit * 0.27;
    final leafW = unit * 0.11;
    final leafPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(leafW * 1.15, -leafH * 0.45, 0, -leafH)
      ..quadraticBezierTo(-leafW * 0.85, -leafH * 0.45, 0, 0)
      ..close();

    final leafColor = isDark ? const Color(0xFF5CE0B8) : const Color(0xFF129C74);
    final veinColor = isDark ? const Color(0xFFE6FFF7) : const Color(0xFF86F0CE);

    canvas.drawPath(
      leafPath,
      Paint()
        ..color = leafColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawLine(
      Offset(0, -leafH * 0.08),
      Offset(leafW * 0.05, -leafH * 0.82),
      Paint()
        ..color = veinColor.withValues(alpha: 0.78)
        ..strokeWidth = (unit * 0.012).clamp(1.0, 2.2)
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color, double alpha) {
    if (alpha <= 0.02) return;
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color.withValues(alpha: alpha));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    final cx = size.width * 0.5;
    final cy = size.height * 0.54;

    // 1. Soft lavender/iris radial halo
    if (haloScale > 0.01) {
      final haloR = unit * 0.44 * haloScale;
      final haloColor = isDark
          ? const Color(0xFF5E54E8)
          : const Color(0xFFC4BFFA);
      canvas.drawCircle(
        Offset(cx, cy - unit * 0.04),
        haloR,
        Paint()
          ..shader = RadialGradient(
            colors: [
              haloColor.withValues(alpha: isDark ? 0.34 : 0.42),
              haloColor.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: Offset(cx, cy - unit * 0.04), radius: haloR),
          ),
      );
    }

    // 2. Ground contact shadow
    final groundAlpha = (isDark ? 0.46 : 0.14) * stone1Progress.clamp(0.0, 1.0);
    if (groundAlpha > 0.01) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy + unit * 0.255),
          width: unit * 0.66,
          height: unit * 0.09,
        ),
        Paint()
          ..color = (isDark ? Colors.black : const Color(0xFF1E1B3A))
              .withValues(alpha: groundAlpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.04),
      );
    }

    // Subtle staggered harmonic breathing wave
    final w1 = math.sin(phase * 2 * math.pi) * unit * 0.008;
    final w2 = math.sin((phase + 0.16) * 2 * math.pi) * unit * 0.012;
    final w3 = math.sin((phase + 0.32) * 2 * math.pi) * unit * 0.016;
    final sway = math.sin((phase + 0.2) * 2 * math.pi) * 0.09;

    // Palette tokens matching Splash #1 Light & Dark
    final c1 = isDark ? const Color(0xFF2D2B59) : const Color(0xFF1E1B3A);
    final h1 = isDark ? const Color(0xFF8E87E8) : const Color(0xFF6862A8);
    final c2 = isDark ? const Color(0xFF685FF2) : const Color(0xFF5E54E8);
    final h2 = isDark ? const Color(0xFFDCD8FF) : const Color(0xFFB9B4FF);
    final c3 = isDark ? const Color(0xFFDDD9FF) : const Color(0xFFC7C2FA);
    final h3 = Colors.white;

    // Bottom stone (largest)
    final s1Y = cy + unit * 0.145 + w1 + (1.0 - stone1Progress.clamp(0.0, 1.0)) * unit * 0.12;
    _drawPebble(
      canvas,
      center: Offset(cx, s1Y),
      rx: unit * 0.32,
      ry: unit * 0.118,
      angleDeg: 1.0,
      fill: c1,
      highlight: h1,
      opacity: stone1Progress.clamp(0.0, 1.0),
      ghost: stone1Progress < 0.05,
    );

    // Middle stone (vibrant iris)
    final s2Ghost = stone2Progress < 0.05;
    final s2Active = stone2Progress.clamp(0.0, 1.0);
    final s2Y = cy - unit * 0.025 + w2 - (1.0 - (s2Ghost ? 1.0 : s2Active)) * unit * 0.16;
    _drawPebble(
      canvas,
      center: Offset(cx - unit * 0.01, s2Y),
      rx: unit * 0.235,
      ry: unit * 0.098,
      angleDeg: -3.0,
      fill: c2,
      highlight: h2,
      opacity: s2Ghost ? 1.0 : s2Active,
      ghost: s2Ghost,
    );

    // Top stone (soft periwinkle)
    final s3Ghost = stone3Progress < 0.05;
    final s3Active = stone3Progress.clamp(0.0, 1.0);
    final s3Y = cy - unit * 0.165 + w3 - (1.0 - (s3Ghost ? 1.0 : s3Active)) * unit * 0.16;
    _drawPebble(
      canvas,
      center: Offset(cx + unit * 0.015, s3Y),
      rx: unit * 0.145,
      ry: unit * 0.075,
      angleDeg: 4.0,
      fill: c3,
      highlight: h3,
      opacity: s3Ghost ? 1.0 : s3Active,
      ghost: s3Ghost,
    );

    // Mint sprout leaf tucked beside top stone
    _drawLeaf(
      canvas,
      Offset(cx + unit * 0.115, s3Y - unit * 0.015),
      unit,
      sway,
      leafProgress.clamp(0.0, 1.15),
    );

    // Subtle drifting sparkles (for ambient hero & 100% completion celebration)
    if (showSparkles) {
      final sp1 = (math.sin(phase * 2 * math.pi) * 0.5 + 0.5);
      final sp2 = (math.sin((phase + 0.45) * 2 * math.pi) * 0.5 + 0.5);
      final spColor = isDark ? AppPalette.darkBlossomAccent : AppPalette.blossomDeep;
      final mintColor = isDark ? AppPalette.darkSageAccent : AppPalette.sageAccent;
      _drawSparkle(
        canvas,
        Offset(cx - unit * 0.30, cy - unit * 0.16 - sp1 * unit * 0.03),
        unit * 0.036,
        spColor,
        0.25 + sp1 * 0.55,
      );
      _drawSparkle(
        canvas,
        Offset(cx + unit * 0.31, cy - unit * 0.06 - sp2 * unit * 0.03),
        unit * 0.028,
        mintColor,
        0.25 + sp2 * 0.60,
      );
      _drawSparkle(
        canvas,
        Offset(cx - unit * 0.20, cy - unit * 0.31 + sp2 * unit * 0.02),
        unit * 0.022,
        spColor,
        0.20 + sp2 * 0.45,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PebbleCairnPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.phase != phase ||
      oldDelegate.shimmerProgress != shimmerProgress ||
      oldDelegate.stone1Progress != stone1Progress ||
      oldDelegate.stone2Progress != stone2Progress ||
      oldDelegate.stone3Progress != stone3Progress ||
      oldDelegate.leafProgress != leafProgress ||
      oldDelegate.haloScale != haloScale ||
      oldDelegate.showSparkles != showSparkles;
}

/// Ambient floating + shimmering Pebble cairn used on Welcome, Auth, and Setup screens.
class AnimatedPebbleCairn extends StatefulWidget {
  const AnimatedPebbleCairn({
    super.key,
    required this.size,
    this.showSparkles = true,
  });

  final double size;
  final bool showSparkles;

  @override
  State<AnimatedPebbleCairn> createState() => _AnimatedPebbleCairnState();
}

class _AnimatedPebbleCairnState extends State<AnimatedPebbleCairn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    if (disableMotion) {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: 'Pebble stacked zen stones with mint sprout',
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: disableMotion
            ? CustomPaint(
                painter: PebbleCairnPainter(
                  isDark: isDark,
                  showSparkles: widget.showSparkles,
                ),
              )
            : AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  // Periodic subtle sheen sweep during the first 28% of each cycle
                  final v = _ctrl.value;
                  final shimmer = v < 0.28 ? (v / 0.28) * 1.4 - 0.2 : -1.0;
                  return CustomPaint(
                    painter: PebbleCairnPainter(
                      isDark: isDark,
                      phase: v,
                      shimmerProgress: shimmer,
                      showSparkles: widget.showSparkles,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Interactive Pebble cairn for Today's Daily Progress banner.
/// Stones smoothly illuminate and stack as `ratio` moves from 0.0 -> 1.0,
/// and the mint leaf + celebratory shimmer bloom at 100%.
class AnimatedPebbleProgressCairn extends StatefulWidget {
  const AnimatedPebbleProgressCairn({
    super.key,
    required this.ratio,
    required this.allDone,
  });

  final double ratio;
  final bool allDone;

  @override
  State<AnimatedPebbleProgressCairn> createState() =>
      _AnimatedPebbleProgressCairnState();
}

class _AnimatedPebbleProgressCairnState
    extends State<AnimatedPebbleProgressCairn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    if (disableMotion) {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final r = widget.ratio.clamp(0.0, 1.0);

    // Map daily completion ratio onto the 3 stones + mint leaf:
    // Stone 1 is always grounded; Stone 2 activates at >0%; Stone 3 at >=50%; Leaf blooms at 100%.
    final targetS2 = r > 0.0 ? ((r / 0.5).clamp(0.35, 1.0)) : 0.0;
    final targetS3 = r >= 0.5 ? (((r - 0.5) / 0.5).clamp(0.35, 1.0)) : 0.0;
    final targetLeaf = widget.allDone ? 1.0 : (r >= 0.75 ? 0.55 : 0.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetS2),
      duration: disableMotion ? Duration.zero : const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, s2, _) {
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetS3),
          duration: disableMotion
              ? Duration.zero
              : const Duration(milliseconds: 460),
          curve: Curves.easeOutBack,
          builder: (context, s3, _) {
            return TweenAnimationBuilder<double>(
              tween: Tween<double>(end: targetLeaf),
              duration: disableMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (context, leaf, _) {
                if (disableMotion) {
                  return CustomPaint(
                    painter: PebbleCairnPainter(
                      isDark: isDark,
                      stone1Progress: 1.0,
                      stone2Progress: s2,
                      stone3Progress: s3,
                      leafProgress: leaf,
                      showSparkles: widget.allDone,
                    ),
                  );
                }
                return AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) {
                    final v = _ctrl.value;
                    final shimmer = widget.allDone && v < 0.35
                        ? (v / 0.35) * 1.4 - 0.2
                        : -1.0;
                    return CustomPaint(
                      painter: PebbleCairnPainter(
                        isDark: isDark,
                        phase: v,
                        shimmerProgress: shimmer,
                        stone1Progress: 1.0,
                        stone2Progress: s2,
                        stone3Progress: s3,
                        leafProgress: leaf,
                        showSparkles: widget.allDone,
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Full-screen opening launch animation matching Splash #1 in Light & Dark mode.
/// Stacks the three pebbles one-by-one with spring settle, blooms the mint leaf,
/// sweeps a soft sheen across the stones, reveals `Pebble.`, and fades out seamlessly.
class PebbleLaunchSplashOverlay extends StatefulWidget {
  const PebbleLaunchSplashOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.onLaunchStart,
  });

  final Widget child;
  final bool enabled;
  final VoidCallback? onLaunchStart;

  @override
  State<PebbleLaunchSplashOverlay> createState() =>
      _PebbleLaunchSplashOverlayState();
}

class _PebbleLaunchSplashOverlayState extends State<PebbleLaunchSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _done = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
    if (!widget.enabled) {
      _done = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done || _started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
    } else {
      widget.onLaunchStart?.call();
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double _interval(double begin, double end, Curve curve) {
    final t = ((_ctrl.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _ctrl.value > 0.85,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final exitT = _interval(0.82, 1.0, Curves.easeInOutCubic);
                final overlayOpacity = 1.0 - exitT;
                final overlayScale = 1.0 + exitT * 0.045;

                final halo = _interval(0.0, 0.34, Curves.easeOutCubic);
                final s1 = _interval(0.04, 0.30, Curves.easeOutBack);
                final s2 = _interval(0.18, 0.45, Curves.easeOutBack);
                final s3 = _interval(0.32, 0.58, Curves.easeOutBack);
                final leaf = _interval(0.46, 0.72, Curves.elasticOut);
                final textT = _interval(0.42, 0.70, Curves.easeOutCubic);
                final shimmer = _ctrl.value >= 0.56 && _ctrl.value <= 0.84
                    ? ((_ctrl.value - 0.56) / 0.28) * 1.4 - 0.2
                    : -1.0;

                return Opacity(
                  opacity: overlayOpacity,
                  child: Transform.scale(
                    scale: overlayScale,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isDark
                              ? const [
                                  Color(0xFF0E0D1D),
                                  Color(0xFF111021),
                                  Color(0xFF191736),
                                ]
                              : const [
                                  Color(0xFFF9F8FE),
                                  Color(0xFFF7F6FC),
                                  Color(0xFFECE9FA),
                                ],
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 210,
                              height: 210,
                              child: CustomPaint(
                                painter: PebbleCairnPainter(
                                  isDark: isDark,
                                  phase: _ctrl.value * 0.4,
                                  shimmerProgress: shimmer,
                                  stone1Progress: s1,
                                  stone2Progress: s2,
                                  stone3Progress: s3,
                                  leafProgress: leaf,
                                  haloScale: halo,
                                  showSparkles: _ctrl.value > 0.52,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Opacity(
                              opacity: textT,
                              child: Transform.translate(
                                offset: Offset(0, (1.0 - textT) * 14),
                                child: Column(
                                  children: [
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Pebble',
                                            style: textTheme.displaySmall
                                                ?.copyWith(
                                              fontSize: 40,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: -1.0,
                                              color: colors.ink,
                                            ),
                                          ),
                                          TextSpan(
                                            text: '.',
                                            style: textTheme.displaySmall
                                                ?.copyWith(
                                              fontSize: 40,
                                              fontWeight: FontWeight.w900,
                                              color: isDark
                                                  ? AppPalette.darkBlossomAccent
                                                  : AppPalette.blossomDot,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Small stones. Daily paths.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colors.inkMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
