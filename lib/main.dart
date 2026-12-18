import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/services/connectivity_service.dart';
import 'core/services/habit_cache.dart';
import 'core/services/home_widget_service.dart';
import 'core/services/offline_sync_queue.dart';
import 'core/services/pin_vault.dart';
import 'core/services/reminder_service.dart';
import 'core/services/sound_effects_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/habit_repository.dart';
import 'state/app_controllers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeController = await ThemeController.load();
  final soundController = await SoundEffectsController.load();

  if (!AppConfig.isSupabaseConfigured) {
    runApp(
      HappitsApp(
        isConfigured: false,
        themeController: themeController,
        soundController: soundController,
        showLaunchSplash: true,
      ),
    );
    return;
  }

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseKey,
    debug: false,
  );

  final client = Supabase.instance.client;
  late final HabitController habitController;

  final connectivityController = ConnectivityController(
    const NativeConnectivityService(),
    onReconnected: () => habitController.syncPendingChanges(),
  );

  final authController = AuthController(
    SupabaseAuthRepository(client),
    pinVault: PrefsPinVault(),
    connectivity: connectivityController,
  );
  await authController.initialize();

  habitController = HabitController(
    SupabaseHabitRepository(client),
    reminders: LocalReminderService(),
    cache: PrefsHabitCache(),
    homeWidget: const MethodChannelHomeWidgetService(),
    syncQueue: PrefsOfflineSyncQueue(),
    connectivity: connectivityController,
    hasLiveAuthSession: () => authController.hasLiveSupabaseSession,
    soundEffects: soundController,
  );

  runApp(
    HappitsApp(
      isConfigured: true,
      authController: authController,
      habitController: habitController,
      connectivityController: connectivityController,
      themeController: themeController,
      soundController: soundController,
      showLaunchSplash: true,
    ),
  );
}
