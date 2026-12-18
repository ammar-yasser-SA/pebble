import 'package:flutter/material.dart';

import 'core/services/connectivity_service.dart';
import 'core/services/sound_effects_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/setup_required_screen.dart';
import 'features/auth/update_password_screen.dart';
import 'features/shell/home_shell.dart';
import 'shared/widgets/connectivity_banner.dart';
import 'shared/widgets/pebble_artwork.dart';
import 'state/app_controllers.dart';

class HappitsApp extends StatelessWidget {
  const HappitsApp({
    super.key,
    required this.isConfigured,
    this.authController,
    this.habitController,
    this.connectivityController,
    required this.themeController,
    this.soundController,
    this.useSystemFont = false,
    this.showLaunchSplash = false,
  });

  final bool isConfigured;
  final AuthController? authController;
  final HabitController? habitController;
  final ConnectivityController? connectivityController;
  final ThemeController themeController;
  final SoundEffectsController? soundController;
  final bool useSystemFont;
  final bool showLaunchSplash;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        final Widget home;
        if (!isConfigured ||
            authController == null ||
            habitController == null) {
          home = const SetupRequiredScreen();
        } else {
          home = ListenableBuilder(
            listenable: authController!,
            builder: (context, _) {
              if (authController!.needsPasswordReset) {
                return UpdatePasswordScreen(authController: authController!);
              }
              if (!authController!.isSignedIn) {
                return AuthScreen(
                  authController: authController!,
                  connectivityController: connectivityController,
                );
              }
              return HomeShell(
                authController: authController!,
                habitController: habitController!,
                themeController: themeController,
                soundController: soundController,
              );
            },
          );
        }

        return MaterialApp(
          title: 'Pebble.',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(useSystemFont: useSystemFont),
          darkTheme: AppTheme.dark(useSystemFont: useSystemFont),
          themeMode: themeController.mode,
          builder: (context, child) {
            Widget content = child ?? const SizedBox.shrink();
            if (connectivityController != null) {
              content = GlobalConnectivityOverlay(
                controller: connectivityController!,
                child: content,
              );
            }
            return PebbleLaunchSplashOverlay(
              enabled: showLaunchSplash,
              onLaunchStart: () => soundController?.play(PebbleSound.open),
              child: content,
            );
          },
          home: home,
        );
      },
    );
  }
}
