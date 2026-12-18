import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'data/repositories/demo_repositories.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/setup_required_screen.dart';
import 'features/shell/home_shell.dart';
import 'state/app_controllers.dart';

class HappitsApp extends StatefulWidget {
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
  State<HappitsApp> createState() => _HappitsAppState();
}

class _HappitsAppState extends State<HappitsApp> {
  DemoAuthRepository? _demoAuthRepo;
  AuthController? _demoAuthController;
  HabitController? _demoHabitController;

  bool get _inDemo => _demoAuthController != null;

  void _enterDemo() {
    if (_inDemo) return;
    final authRepo = DemoAuthRepository(onExitDemo: _exitDemo);
    final habitRepo = DemoHabitRepository();
    setState(() {
      _demoAuthRepo = authRepo;
      _demoAuthController = AuthController(authRepo);
      _demoHabitController = HabitController(habitRepo);
    });
  }

  void _exitDemo() {
    if (!_inDemo) return;
    final oldAuth = _demoAuthController;
    final oldHabit = _demoHabitController;
    final oldRepo = _demoAuthRepo;
    setState(() {
      _demoAuthController = null;
      _demoHabitController = null;
      _demoAuthRepo = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldAuth?.dispose();
      oldHabit?.dispose();
      oldRepo?.dispose();
    });
  }

  @override
  void dispose() {
    _demoAuthController?.dispose();
    _demoHabitController?.dispose();
    _demoAuthRepo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        Widget home;
        if (_inDemo) {
          home = HomeShell(
            key: const ValueKey('demo-shell'),
            authController: _demoAuthController!,
            habitController: _demoHabitController!,
            themeController: widget.themeController,
            isDemoMode: true,
          );
        } else if (!widget.isConfigured ||
            widget.authController == null ||
            widget.habitController == null) {
          home = const SetupRequiredScreen();
        } else {
          home = ListenableBuilder(
            listenable: widget.authController!,
            builder: (context, _) {
              if (!widget.authController!.isSignedIn) {
                return AuthScreen(
                  authController: widget.authController!,
                  onEnterDemo: _enterDemo,
                );
              }
              return HomeShell(
                key: const ValueKey('live-shell'),
                authController: widget.authController!,
                habitController: widget.habitController!,
                themeController: widget.themeController,
              );
            },
          );
        }

        return MaterialApp(
          title: 'Happits',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(useSystemFont: widget.useSystemFont),
          darkTheme: AppTheme.dark(useSystemFont: widget.useSystemFont),
          themeMode: widget.themeController.mode,
          home: home,
        );
      },
    );
  }
}
