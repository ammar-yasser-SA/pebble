import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/theme/app_palette.dart';

/// Global animated frosted pill rendered smoothly across EVERY screen whenever
/// Wi-Fi drops, changes queue offline, or connectivity returns and syncs.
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
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    if (disableMotion) {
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

        final pillBg = isOffline
            ? colors.blossomWash.withValues(alpha: isDark ? 0.92 : 0.94)
            : colors.sageWash.withValues(alpha: isDark ? 0.92 : 0.94);
        final accent = isOffline ? colors.blossomInk : colors.sageInk;

        final pending = widget.controller.pendingSyncCount;
        final synced = widget.controller.lastSyncedCount;

        final String message;
        if (isOffline) {
          message = pending > 0
              ? 'Offline · $pending ${pending == 1 ? 'change' : 'changes'} saved locally'
              : 'No Wi-Fi · Offline mode active';
        } else if (isSyncing) {
          message = pending > 0
              ? 'Back online · Syncing $pending ${pending == 1 ? 'change' : 'changes'}...'
              : 'Back online · Reconnecting...';
        } else {
          message = synced > 0
              ? 'Back online · Synced $synced ${synced == 1 ? 'change' : 'changes'}'
              : 'Back online · Everything synced';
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
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                            borderRadius: BorderRadius.circular(24),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _AnimatedStatusBadge(
                                      phase: phase,
                                      accent: accent,
                                      controller: _pulseCtrl,
                                      disableMotion: disableMotion,
                                    ),
                                    const SizedBox(width: 9),
                                    Flexible(
                                      child: Text(
                                        message,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: colors.ink,
                                          fontWeight: FontWeight.w700,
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
      _ => Icons.cloud_done_rounded,
    };

    if (disableMotion || phase == SyncBannerPhase.synced) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 15, color: accent),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(controller.value);
        if (phase == SyncBannerPhase.syncing) {
          return Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Transform.rotate(
              angle: controller.value * 6.28318,
              child: Icon(icon, size: 15, color: accent),
            ),
          );
        }

        // Subtle pulsing halo around the Wi-Fi-off icon while offline
        return SizedBox(
          width: 26,
          height: 26,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 0.85 + t * 0.45,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: (1 - t) * 0.28),
                  ),
                ),
              ),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: accent),
              ),
            ],
          ),
        );
      },
    );
  }
}
