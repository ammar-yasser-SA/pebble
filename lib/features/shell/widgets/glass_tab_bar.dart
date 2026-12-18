import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_palette.dart';
import '../../../shared/widgets/pebble_motion.dart';

class GlassTabItem {
  const GlassTabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Floating full-pill frosted-glass bottom bar matching the soft reference aesthetic:
/// translucent blur surface, gliding capsule indicator, and warm blossom-rose active tint.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GlassTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final activeTint = colors.blossomInk;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        disableMotion ? Duration.zero : const Duration(milliseconds: 240);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(36),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                blurRadius: 26,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                height: 70,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            const Color(0xFF232145).withValues(alpha: 0.84),
                            const Color(0xFF17162E).withValues(alpha: 0.90),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.92),
                            const Color(0xFFF3F1FD).withValues(alpha: 0.88),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: (isDark ? AppPalette.darkBlossomAccent : colors.border)
                        .withValues(alpha: isDark ? 0.22 : 0.92),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final tabWidth = constraints.maxWidth / items.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          left: selectedIndex * tabWidth,
                          top: 0,
                          bottom: 0,
                          width: tabWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        const Color(0xFF3A357A)
                                            .withValues(alpha: 0.90),
                                        const Color(0xFF282552)
                                            .withValues(alpha: 0.92),
                                      ]
                                    : const [
                                        Color(0xFFECE9FD),
                                        Color(0xFFE0DBFC),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Expanded(
                                child: _GlassTabButton(
                                  item: items[i],
                                  selected: i == selectedIndex,
                                  activeTint: activeTint,
                                  inactiveColor: colors.ink,
                                  duration: duration,
                                  onTap: () {
                                    if (i != selectedIndex) {
                                      HapticFeedback.selectionClick();
                                      onSelected(i);
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassTabButton extends StatelessWidget {
  const _GlassTabButton({
    required this.item,
    required this.selected,
    required this.activeTint,
    required this.inactiveColor,
    required this.duration,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool selected;
  final Color activeTint;
  final Color inactiveColor;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: PebbleTapScale(
        pressedScale: 0.91,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.10 : 0.96,
                duration: duration,
                curve: Curves.easeOutBack,
                child: Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: selected ? activeTint : inactiveColor,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: duration,
                curve: Curves.easeOutCubic,
                style: (textTheme.bodySmall ?? const TextStyle(fontSize: 11.5))
                    .copyWith(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? activeTint : inactiveColor,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
