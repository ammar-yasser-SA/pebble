import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';

/// Cached GLSL FragmentProgram loader for `shaders/liquid_mercury.frag`.
class _LiquidMercuryShaderCache {
  static ui.FragmentProgram? _program;
  static Future<ui.FragmentProgram?>? _loading;

  static Future<ui.FragmentProgram?> load() {
    if (_program != null) return Future.value(_program);
    return _loading ??= _loadInternal();
  }

  static Future<ui.FragmentProgram?> _loadInternal() async {
    try {
      _program = await ui.FragmentProgram.fromAsset('shaders/liquid_mercury.frag');
      return _program;
    } catch (_) {
      return null;
    }
  }
}

/// Paints ONLY the 3D raymarched liquid-mercury orb (100% transparent outside)
/// so there is never any visible square bounding box on Light or Dark backdrops.
class _LiquidMercuryPainter extends CustomPainter {
  const _LiquidMercuryPainter({
    required this.program,
    required this.time,
    required this.merge,
    required this.ripple,
    required this.mass,
    required this.isDark,
  });

  final ui.FragmentProgram? program;
  final double time;
  final double merge;
  final double ripple;
  final double mass;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final prog = program;
    if (prog != null) {
      final shader = prog.fragmentShader();
      shader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, time)
        ..setFloat(3, merge)
        ..setFloat(4, ripple)
        ..setFloat(5, mass)
        ..setFloat(6, isDark ? 1.0 : 0.0);
      canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
      return;
    }

    // Brushed-chrome metallic fallback (headless widget tests)
    final unit = math.min(size.width, size.height);
    final cx = size.width * 0.5;
    final cy = size.height * 0.46 + math.sin(time * 1.35) * unit * 0.02;
    final rx = unit * (0.36 + 0.04 * mass);
    final ry = unit * (0.26 + 0.03 * mass);

    if (merge > 0.01 && merge < 0.99) {
      final dy = ui.lerpDouble(size.height * 0.92, cy + ry * 0.35, merge)!;
      final dr = unit * (0.095 * (1.0 - merge * 0.35));
      canvas.drawCircle(
        Offset(cx + math.sin(merge * math.pi) * unit * 0.06, dy),
        dr,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.4),
            colors: [
              Color(0xFFF6F8FC),
              Color(0xFF8C97AB),
              Color(0xFF232730),
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, dy), radius: dr)),
      );
    }

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(-0.46);
    final rect = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(ry));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFFF4F7FC),
                  Color(0xFF9EA8BA),
                  Color(0xFF20242E),
                  Color(0xFF89A4D8),
                ]
              : const [
                  Color(0xFFFFFFFF),
                  Color(0xFFB4BDCB),
                  Color(0xFF3E4654),
                  Color(0xFF6A8CE0),
                ],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidMercuryPainter old) =>
      old.program != program ||
      old.time != time ||
      old.merge != merge ||
      old.ripple != ripple ||
      old.mass != mass ||
      old.isDark != isDark;
}

/// Reference studio floor directly beneath the floating liquid mercury pebble:
/// crisp elliptical dark contact shadow resting on a soft horizontal studio table sheen.
class _OrbStudioFloorShadow extends StatelessWidget {
  const _OrbStudioFloorShadow({
    required this.orbSize,
    required this.isDark,
    required this.ripple,
    required this.mass,
  });

  final double orbSize;
  final bool isDark;
  final double ripple;
  final double mass;

  @override
  Widget build(BuildContext context) {
    final shadowW = orbSize * (0.34 + 0.03 * mass);

    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Soft horizontal studio table sheen band directly under the orb on Dark Mode
          if (isDark)
            Positioned(
              bottom: -orbSize * 0.02,
              left: 0,
              right: 0,
              child: Container(
                height: orbSize * 0.36,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.1),
                    radius: 0.95,
                    colors: [
                      const Color(0xFF2B3444)
                          .withValues(alpha: 0.44 + 0.12 * ripple),
                      const Color(0xFF171D28).withValues(alpha: 0.16),
                      const Color(0xFF0A0B0E).withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          // Wide, sleek horizontal elliptical studio shadow (scaled circular RadialGradient
          // so it spans full shadowW horizontally instead of collapsing into a small dot)
          Positioned(
            bottom: orbSize * 0.14 - shadowW * 0.43,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(1.0, 0.14, 1.0),
              child: Container(
                width: shadowW,
                height: shadowW,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (isDark ? Colors.black : const Color(0xFF1F2937))
                          .withValues(alpha: isDark ? 0.85 : 0.24),
                      (isDark ? Colors.black : const Color(0xFF1F2937))
                          .withValues(alpha: isDark ? 0.36 : 0.08),
                      (isDark ? Colors.black : const Color(0xFF1F2937))
                          .withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.52, 1.0],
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

/// Calm floating 3D Liquid Mercury & Titanium Chrome pebble used on PIN Lock,
/// Auth, and Setup screens — completely borderless & unclipped.
class AnimatedPebbleCairn extends StatefulWidget {
  const AnimatedPebbleCairn({
    super.key,
    required this.size,
    this.showSparkles = false,
  });

  final double size;
  final bool showSparkles;

  @override
  State<AnimatedPebbleCairn> createState() => _AnimatedPebbleCairnState();
}

class _AnimatedPebbleCairnState extends State<AnimatedPebbleCairn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  ui.FragmentProgram? _program;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _LiquidMercuryShaderCache.load().then((prog) {
      if (mounted && prog != null) {
        setState(() => _program = prog);
      }
    });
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: 'Liquid titanium mercury pebble',
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            _OrbStudioFloorShadow(
              orbSize: widget.size,
              isDark: isDark,
              ripple: 0.0,
              mass: 0.72,
            ),
            SizedBox(
              width: widget.size,
              height: widget.size,
              child: disableMotion
                  ? CustomPaint(
                      painter: _LiquidMercuryPainter(
                        program: _program,
                        time: 1.2,
                        merge: 0.0,
                        ripple: 0.0,
                        mass: 0.72,
                        isDark: isDark,
                      ),
                    )
                  : AnimatedBuilder(
                      animation: _ctrl,
                      builder: (context, _) => CustomPaint(
                        painter: _LiquidMercuryPainter(
                          program: _program,
                          time: _ctrl.value * 12.0 * math.pi / 3.0,
                          merge: 0.0,
                          ripple: 0.0,
                          mass: 0.72,
                          isDark: isDark,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Commanding hero 3D Liquid Mercury Orb for Today — fills the upper stage cleanly
/// with unclipped studio floor shadow and real 3D droplet coalescence on every check-off.
class AnimatedPebbleProgressCairn extends StatefulWidget {
  const AnimatedPebbleProgressCairn({
    super.key,
    required this.ratio,
    required this.allDone,
    this.size = 276,
    this.completedCount = 0,
    this.mergeTrigger = 0,
  });

  final double ratio;
  final bool allDone;
  final double size;
  final int completedCount;
  final int mergeTrigger;

  @override
  State<AnimatedPebbleProgressCairn> createState() =>
      _AnimatedPebbleProgressCairnState();
}

class _AnimatedPebbleProgressCairnState
    extends State<AnimatedPebbleProgressCairn> with TickerProviderStateMixin {
  late final AnimationController _timeCtrl;
  late final AnimationController _mergeCtrl;
  late final AnimationController _rippleCtrl;
  ui.FragmentProgram? _program;
  double _displayMass = 0.0;

  @override
  void initState() {
    super.initState();
    _displayMass = widget.ratio.clamp(0.0, 1.0);
    _timeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _mergeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 820),
    );
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _mergeCtrl.addListener(_onMergeTick);

    _LiquidMercuryShaderCache.load().then((prog) {
      if (mounted && prog != null) {
        setState(() => _program = prog);
      }
    });
  }

  void _onMergeTick() {
    if (_mergeCtrl.value >= 0.56 &&
        !_rippleCtrl.isAnimating &&
        _rippleCtrl.value == 0.0) {
      _rippleCtrl.forward(from: 0.0);
    }
  }

  void _fireDropletMerge() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _rippleCtrl.value = 0.0;
    _mergeCtrl.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _timeCtrl.stop();
    } else if (!_timeCtrl.isAnimating) {
      _timeCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedPebbleProgressCairn oldWidget) {
    super.didUpdateWidget(oldWidget);
    final grew = widget.completedCount > oldWidget.completedCount ||
        widget.ratio > oldWidget.ratio + 0.001 ||
        widget.mergeTrigger > oldWidget.mergeTrigger;
    if (grew) {
      _fireDropletMerge();
    }
    _displayMass = widget.ratio.clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _mergeCtrl.removeListener(_onMergeTick);
    _timeCtrl.dispose();
    _mergeCtrl.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTap: () {
        if (!disableMotion) {
          _rippleCtrl.forward(from: 0.0);
        }
      },
      child: Semantics(
        label: widget.allDone
            ? 'Full liquid titanium pebble — all daily habits complete'
            : 'Liquid titanium mercury orb showing daily consistency',
        image: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _displayMass),
          duration: disableMotion
              ? Duration.zero
              : const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (context, smoothMass, _) {
            return SizedBox(
              width: double.infinity,
              height: widget.size,
              child: disableMotion
                  ? Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        _OrbStudioFloorShadow(
                          orbSize: widget.size,
                          isDark: isDark,
                          ripple: 0.0,
                          mass: smoothMass,
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: widget.size,
                          child: CustomPaint(
                            painter: _LiquidMercuryPainter(
                              program: _program,
                              time: 1.0,
                              merge: 0.0,
                              ripple: 0.0,
                              mass: smoothMass,
                              isDark: isDark,
                            ),
                          ),
                        ),
                      ],
                    )
                  : AnimatedBuilder(
                      animation: Listenable.merge(
                        [_timeCtrl, _mergeCtrl, _rippleCtrl],
                      ),
                      builder: (context, _) {
                        final rippleStrength = _rippleCtrl.isAnimating
                            ? (1.0 - Curves.easeOut.transform(_rippleCtrl.value))
                            : 0.0;
                        return Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            _OrbStudioFloorShadow(
                              orbSize: widget.size,
                              isDark: isDark,
                              ripple: rippleStrength,
                              mass: smoothMass,
                            ),
                            SizedBox(
                              width: double.infinity,
                              height: widget.size,
                              child: CustomPaint(
                                painter: _LiquidMercuryPainter(
                                  program: _program,
                                  time: _timeCtrl.value * 12.0 * math.pi / 3.0,
                                  merge: _mergeCtrl.isAnimating
                                      ? _mergeCtrl.value
                                      : 0.0,
                                  ripple: rippleStrength,
                                  mass: smoothMass,
                                  isDark: isDark,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            );
          },
        ),
      ),
    );
  }
}

/// Studio opening launch ritual on Titanium Obsidian / Brushed Silver gradient.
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
  ui.FragmentProgram? _program;
  bool _done = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
    if (!widget.enabled) {
      _done = true;
    }
    _LiquidMercuryShaderCache.load().then((prog) {
      if (mounted && prog != null) {
        setState(() => _program = prog);
      }
    });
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
                final exitT = _interval(0.80, 1.0, Curves.easeInOutCubic);
                final overlayOpacity = 1.0 - exitT;
                final mergeT = _interval(0.06, 0.56, Curves.easeInOutCubic);
                final rippleT = _ctrl.value > 0.36
                    ? (1.0 - _interval(0.36, 0.84, Curves.easeOut))
                    : 0.0;
                final textT = _interval(0.36, 0.68, Curves.easeOutCubic);

                return Opacity(
                  opacity: overlayOpacity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.0, -0.22),
                        radius: 1.05,
                        colors: isDark
                            ? const [Color(0xFF1A202C), Color(0xFF090A0D)]
                            : const [Color(0xFFFFFFFF), Color(0xFFE7EBF2)],
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 240,
                            height: 240,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                _OrbStudioFloorShadow(
                                  orbSize: 240,
                                  isDark: isDark,
                                  ripple: rippleT,
                                  mass: 0.35 + 0.55 * mergeT,
                                ),
                                SizedBox(
                                  width: 240,
                                  height: 240,
                                  child: CustomPaint(
                                    painter: _LiquidMercuryPainter(
                                      program: _program,
                                      time: _ctrl.value * 3.0,
                                      merge: mergeT,
                                      ripple: rippleT,
                                      mass: 0.35 + 0.55 * mergeT,
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Opacity(
                            opacity: textT,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - textT) * 10),
                              child: Column(
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Pebble',
                                          style: textTheme.displaySmall?.copyWith(
                                            fontSize: 34,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -1.0,
                                            color: colors.ink,
                                          ),
                                        ),
                                        TextSpan(
                                          text: '.',
                                          style: textTheme.displaySmall?.copyWith(
                                            fontSize: 34,
                                            fontWeight: FontWeight.w700,
                                            color: colors.accent,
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
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
