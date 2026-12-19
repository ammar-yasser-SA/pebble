import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/theme/app_palette.dart';

/// Sleek frosted titanium connectivity pill across every screen.
class GlobalConnectivityOverlay extends StatefulWidget {
  const GlobalConnectivityOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  final ConnectivityController controller;
  final Widget child;

  @override
  State<GlobalConnectivityOverlay> createState() =>
      _GlobalConnectivityOverlayState();
}

class _GlobalConnectivityOverlayState extends State<GlobalConnectivityOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulseCtrl.stop();
    } else if (!_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final phase = widget.controller.phase;
        final visible = phase != SyncBannerPhase.hidden;
        final colors = context.happitsColors;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final textTheme = Theme.of(context).textTheme;

        final isOffline = phase == SyncBannerPhase.offline;
        final isSyncing = phase == SyncBannerPhase.syncing;

        final pending = widget.controller.pendingSyncCount;
        final synced = widget.controller.lastSyncedCount;

        final String message;
        if (isOffline) {
          message = pending > 0
              ? 'Offline · $pending ${pending == 1 ? 'change' : 'changes'} kept safe locally'
              : 'Offline — your habits stay safe on this phone.';
        } else if (isSyncing) {
          message = pending > 0
              ? 'Back online · Syncing $pending ${pending == 1 ? 'change' : 'changes'}…'
              : 'Back online · Reconnecting…';
        } else {
          message = synced > 0
              ? 'Back online · Synced $synced ${synced == 1 ? 'change' : 'changes'}'
              : 'Back online · All caught up';
        }

        return Stack(
          children: [
            widget.child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: IgnorePointer(
                  ignoring: true,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: AnimatedSlide(
                      offset: visible ? Offset.zero : const Offset(0, -1.4),
                      duration: disableMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: visible ? 1.0 : 0.0,
                        duration: disableMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surface.withValues(
                                    alpha: isDark ? 0.88 : 0.94,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: isOffline
                                        ? colors.accent.withValues(alpha: 0.45)
                                        : colors.border,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _AnimatedStatusBadge(
                                      phase: phase,
                                      accent: colors.accent,
                                      controller: _pulseCtrl,
                                      disableMotion: disableMotion,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        message,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colors.ink,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AnimatedStatusBadge extends StatelessWidget {
  const _AnimatedStatusBadge({
    required this.phase,
    required this.accent,
    required this.controller,
    required this.disableMotion,
  });

  final SyncBannerPhase phase;
  final Color accent;
  final AnimationController controller;
  final bool disableMotion;

  @override
  Widget build(BuildContext context) {
    final icon = switch (phase) {
      SyncBannerPhase.offline => Icons.wifi_off_rounded,
      SyncBannerPhase.syncing => Icons.sync_rounded,
      _ => Icons.check_rounded,
    };

    if (disableMotion || phase == SyncBannerPhase.synced) {
      return Icon(icon, size: 15, color: accent);
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (phase == SyncBannerPhase.syncing) {
          return Transform.rotate(
            angle: controller.value * 6.28318,
            child: Icon(icon, size: 15, color: accent),
          );
        }
        return Opacity(
          opacity: 0.55 + 0.45 * controller.value,
          child: Icon(icon, size: 15, color: accent),
        );
      },
    );
  }
}
