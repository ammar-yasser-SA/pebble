import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';

/// Atmospheric Lavender Cloud (light) / Midnight Indigo (dark) gradient canvas
/// with subtle corner aurora glows that keep content crisp and modern.
class PebbleBackdrop extends StatelessWidget {
  const PebbleBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFF0C0B1B),
                  Color(0xFF121126),
                  Color(0xFF1A1838),
                ]
              : const [
                  Color(0xFFFAF9FE),
                  Color(0xFFF5F3FC),
                  Color(0xFFECE9FA),
                ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft iris aurora glow top-right
          IgnorePointer(
            child: Align(
              alignment: const Alignment(1.15, -1.05),
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (isDark
                              ? const Color(0xFF5E54E8)
                              : const Color(0xFFA59EFF))
                          .withValues(alpha: isDark ? 0.22 : 0.24),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Gentle mint balance glow bottom-left
          IgnorePointer(
            child: Align(
              alignment: const Alignment(-1.15, 0.95),
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (isDark
                              ? const Color(0xFF5CE0B8)
                              : const Color(0xFF5CE0B8))
                          .withValues(alpha: isDark ? 0.09 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Tactile spring press-scale wrapper for buttons, pills, and interactive cards.
class PebbleTapScale extends StatefulWidget {
  const PebbleTapScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.96,
    this.haptic = false,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;
  final bool haptic;

  @override
  State<PebbleTapScale> createState() => _PebbleTapScaleState();
}

class _PebbleTapScaleState extends State<PebbleTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    if (value && widget.haptic) {
      HapticFeedback.selectionClick();
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: (!disableMotion && _pressed) ? widget.pressedScale : 1.0,
        duration: disableMotion
            ? Duration.zero
            : Duration(milliseconds: _pressed ? 95 : 190),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Modern gradient primary button wrapping a Material [FilledButton] so semantics,
/// focus, ripple, and widget tests stay 100% native while gaining gradient depth,
/// ambient shadow glow, and spring press motion.
class PebbleGradientButton extends StatelessWidget {
  const PebbleGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 56,
    this.radius = 18,
    this.expand = true,
    this.padding,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final double radius;
  final bool expand;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;

    final gradientColors = isDark
        ? const [Color(0xFF7269F7), Color(0xFFA59EFF)]
        : const [Color(0xFF1E1B3A), Color(0xFF4C43CC), Color(0xFF6359F0)];
    final fg = isDark ? AppPalette.darkCanvas : Colors.white;

    return PebbleTapScale(
      enabled: enabled,
      pressedScale: 0.965,
      haptic: true,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.52,
        duration: const Duration(milliseconds: 160),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: (isDark
                              ? AppPalette.darkBlossomAccent
                              : AppPalette.blossomDeep)
                          .withValues(alpha: isDark ? 0.24 : 0.30),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          child: FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: fg,
              disabledForegroundColor: fg,
              minimumSize: Size(expand ? double.infinity : 0, height),
              padding: padding,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
              ),
              elevation: 0,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
