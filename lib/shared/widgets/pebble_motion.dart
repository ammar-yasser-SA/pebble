import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';

/// Full-bleed studio cyclorama gradient backdrop with soft liquid-silver & ice
/// ambient depth behind the frosted glass cards, pills, and floating dock.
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
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [
                  Color(0xFF0A0C10),
                  Color(0xFF131823),
                  Color(0xFF0B0E14),
                  Color(0xFF07080B),
                ]
              : const [
                  Color(0xFFFAFBFE),
                  Color(0xFFF3F5FA),
                  Color(0xFFE7ECF5),
                  Color(0xFFE1E7F2),
                ],
          stops: const [0.0, 0.32, 0.72, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft cool-chrome ambient light pool on upper-right (gives frosted glass real depth)
          IgnorePointer(
            child: Align(
              alignment: const Alignment(0.95, 0.18),
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: isDark
                        ? [
                            const Color(0xFF4F7AD6).withValues(alpha: 0.16),
                            const Color(0xFF4F7AD6).withValues(alpha: 0.0),
                          ]
                        : [
                            const Color(0xFFBBD2FB).withValues(alpha: 0.42),
                            const Color(0xFFBBD2FB).withValues(alpha: 0.0),
                          ],
                  ),
                ),
              ),
            ),
          ),
          // Soft silver-mist light ribbon lower-left behind habit cards & floating dock
          IgnorePointer(
            child: Align(
              alignment: const Alignment(-0.95, 0.78),
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: isDark
                        ? [
                            const Color(0xFF6B85B8).withValues(alpha: 0.14),
                            const Color(0xFF6B85B8).withValues(alpha: 0.0),
                          ]
                        : [
                            const Color(0xFFC5D2E8).withValues(alpha: 0.46),
                            const Color(0xFFC5D2E8).withValues(alpha: 0.0),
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

/// Tactile spring press-scale wrapper for buttons, pills, and glass rows.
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
            : Duration(milliseconds: _pressed ? 95 : 220),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Brushed-titanium primary button with metallic sheen gradient and crisp shadow.
class PebbleGradientButton extends StatelessWidget {
  const PebbleGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 54,
    this.radius = 16,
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
        ? const [Color(0xFFFFFFFF), Color(0xFFDCE3EE)]
        : const [Color(0xFF1F242E), Color(0xFF0C0E12)];
    final fg = isDark ? AppPalette.darkCanvas : Colors.white;

    return PebbleTapScale(
      enabled: enabled,
      pressedScale: 0.97,
      haptic: true,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.45,
        duration: const Duration(milliseconds: 160),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: gradientColors,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.16),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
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
