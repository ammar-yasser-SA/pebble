import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/setup_required_screen.dart';
import 'features/auth/update_password_screen.dart';
import 'features/shell/home_shell.dart';
import 'state/app_controllers.dart';

class HappitsApp extends StatelessWidget {
  const HappitsApp({
    super.key,
    required this.isConfigured,
    this.authController,
    this.habitController,
    required this.themeController,
    this.useSystemFont = false,
  });

  final bool isConfigured;
  final AuthController? authController;
  final HabitController? habitController;
  final ThemeController themeController;
  final bool useSystemFont;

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
                return AuthScreen(authController: authController!);
              }
              return HomeShell(
                authController: authController!,
                habitController: habitController!,
                themeController: themeController,
              );
            },
          );
        }

        return MaterialApp(
          title: 'Happits.',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(useSystemFont: useSystemFont),
          darkTheme: AppTheme.dark(useSystemFont: useSystemFont),
          themeMode: themeController.mode,
          home: home,
        );
      },
    );
  }
}
