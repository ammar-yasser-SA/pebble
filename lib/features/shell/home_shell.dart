import 'package:flutter/material.dart';

import '../../core/services/sound_effects_service.dart';
import '../../data/models/habit.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../state/app_controllers.dart';
import '../habits/habit_editor_sheet.dart';
import '../habits/habits_screen.dart';
import '../insights/insights_screen.dart';
import '../profile/profile_screen.dart';
import '../today/today_screen.dart';
import 'widgets/glass_tab_bar.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.authController,
    required this.habitController,
    required this.themeController,
    this.soundController,
  });

  final AuthController authController;
  final HabitController habitController;
  final ThemeController themeController;
  final SoundEffectsController? soundController;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  static const _tabs = [
    GlassTabItem(
      label: 'Today',
      icon: Icons.wb_sunny_outlined,
      selectedIcon: Icons.wb_sunny_rounded,
    ),
    GlassTabItem(
      label: 'Habits',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
    ),
    GlassTabItem(
      label: 'Insights',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
    ),
    GlassTabItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final uid = widget.authController.user?.id;
      if (!widget.habitController.hasLoaded &&
          !widget.habitController.isLoading) {
        await widget.habitController.loadAll(userId: uid);
      }
      final action =
          await widget.habitController.homeWidget.consumeLaunchAction();
      if (action == 'new_habit' && mounted) {
        await _openCreateHabit();
      }
    });
  }

  Future<void> _openCreateHabit({HabitDraft? initialDraft}) async {
    final userId = widget.authController.user?.id;
    if (userId == null) return;

    final result = await showHabitEditorSheet(
      context,
      initialDraft: initialDraft,
      onRequestReminderPermission:
          widget.habitController.reminders.requestPermissionIfNeeded,
    );
    if (result?.draft == null || !mounted) return;

    final error = await widget.habitController
        .createHabit(result!.draft!, userId: userId);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      extendBody: true,
      body: PebbleBackdrop(
        child: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: disableMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: switch (_tabIndex) {
                0 => TodayScreen(
                    authController: widget.authController,
                    habitController: widget.habitController,
                    onCreateHabit: _openCreateHabit,
                  ),
                1 => HabitsScreen(
                    habitController: widget.habitController,
                    onCreateHabit: _openCreateHabit,
                  ),
                2 => InsightsScreen(
                    habitController: widget.habitController,
                    onOpenDay: (_) => setState(() => _tabIndex = 0),
                  ),
                _ => ProfileScreen(
                    authController: widget.authController,
                    habitController: widget.habitController,
                    themeController: widget.themeController,
                    soundController: widget.soundController,
                  ),
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: GlassTabBar(
        items: _tabs,
        selectedIndex: _tabIndex,
        onSelected: (i) => setState(() => _tabIndex = i),
      ),
    );
  }
}
