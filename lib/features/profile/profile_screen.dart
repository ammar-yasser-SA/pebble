import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/pin_vault.dart';
import '../../core/services/sound_effects_service.dart';
import '../../core/theme/app_palette.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../state/app_controllers.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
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

  Future<void> _editDisplayName(BuildContext context) async {
    final ctrl = TextEditingController(
      text: authController.user?.displayName ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update display name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter a display name.' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final ok = await authController.updateDisplayName(ctrl.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Display name updated.'
                  : (authController.error ?? 'Could not update name.'),
            ),
          ),
        );
      }
    }
    ctrl.dispose();
  }

  Future<void> _configureOfflinePin(BuildContext context) async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          authController.currentUserHasLocalPin
              ? 'Change 4-digit offline PIN'
              : 'Set 4-digit offline PIN',
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Use this PIN to unlock your account and log habits when Wi-Fi is off.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: pinCtrl,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(
                  labelText: '4-digit PIN',
                  hintText: 'e.g. 2486',
                ),
                validator: (v) => PinCrypto.isValidPin(v ?? '')
                    ? null
                    : 'Enter exactly 4 digits.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(
                  labelText: 'Confirm PIN',
                ),
                validator: (v) =>
                    (v ?? '').trim() == pinCtrl.text.trim()
                        ? null
                        : 'PINs do not match.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final ok = await authController.setOfflinePin(pinCtrl.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? '4-digit offline PIN saved.'
                  : (authController.error ?? 'Could not save PIN.'),
            ),
          ),
        );
      }
    }
    pinCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final hasPin = authController.currentUserHasLocalPin;
    final pending = habitController.pendingSyncCount;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unlink this device?'),
        content: Text(
          pending > 0
              ? 'You have $pending unsynced offline changes. They will stay cached locally until you link your email again.'
              : hasPin
                  ? 'This signs out and removes your 4-digit PIN from this device. Your habits stay safely synced in Supabase.'
                  : 'Your habits stay safely synced in Supabase and will be waiting when you link your account again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Unlink'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      habitController.clear(
        userId: authController.user?.id,
        preserveOfflineData: pending > 0,
      );
      await authController.signOut(removeDevicePin: true);
    }
  }

  Future<void> _lockWithPin(BuildContext context) async {
    if (!authController.currentUserHasLocalPin) {
      await _configureOfflinePin(context);
      if (!authController.currentUserHasLocalPin) return;
    }
    authController.lockApp();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.happitsColors;

    return ListenableBuilder(
      listenable: Listenable.merge([
        authController,
        habitController,
        themeController,
        ?soundController,
      ]),
      builder: (context, _) {
        final user = authController.user;
        final archived = habitController.archivedHabits;
        final hasPin = authController.currentUserHasLocalPin;
        final hasLiveCloud = authController.hasLiveSupabaseSession;
        final pending = habitController.pendingSyncCount;
        final isSyncing = habitController.isSyncing;
        final soundsOn = soundController?.enabled ?? true;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 128),
          children: [
            Text('Profile', style: textTheme.headlineMedium),
            const SizedBox(height: 16),
            BotanicalCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.sageWash,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      (user?.greetingName ?? 'H').substring(0, 1).toUpperCase(),
                      style: textTheme.titleLarge?.copyWith(
                        color: colors.sageInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName.isNotEmpty == true
                              ? user!.displayName
                              : (user?.greetingName ?? 'Account'),
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit name',
                    onPressed: () => _editDisplayName(context),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            BotanicalCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: hasPin ? colors.sageWash : colors.blossomWash,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.pin_outlined,
                      size: 21,
                      color: hasPin ? colors.sageInk : colors.blossomInk,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Device 4-digit PIN', style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          hasPin
                              ? (pending > 0
                                  ? 'Locked to this device · $pending pending sync'
                                  : 'Locked to this device · online & offline')
                              : 'Set a 4-digit PIN to unlock on this device',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _configureOfflinePin(context),
                    child: Text(hasPin ? 'Change' : 'Set PIN'),
                  ),
                ],
              ),
            ),
            if (pending > 0 || !hasLiveCloud) ...[
              const SizedBox(height: 12),
              BotanicalCard(
                borderRadius: 22,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.blossomWash,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        isSyncing
                            ? Icons.sync_rounded
                            : Icons.cloud_upload_outlined,
                        size: 21,
                        color: colors.blossomInk,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cloud sync', style: textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            isSyncing
                                ? 'Syncing $pending ${pending == 1 ? 'change' : 'changes'}...'
                                : !hasLiveCloud
                                    ? (pending > 0
                                        ? '$pending ${pending == 1 ? 'change' : 'changes'} saved locally — link email to sync'
                                        : 'Local PIN mode — link email once to sync to cloud')
                                    : '$pending ${pending == 1 ? 'change' : 'changes'} saved locally — syncs when Wi-Fi returns',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (!isSyncing)
                      TextButton(
                        onPressed: hasLiveCloud
                            ? () => habitController.syncPendingChanges()
                            : () => authController.lockApp(openLinkEmail: true),
                        child: Text(hasLiveCloud ? 'Sync' : 'Link'),
                      ),
                  ],
                ),
              ),
            ],
            if (soundController != null) ...[
              const SizedBox(height: 12),
              BotanicalCard(
                borderRadius: 22,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: soundsOn ? colors.blossomWash : colors.surfaceMuted,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        soundsOn
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        size: 21,
                        color: soundsOn ? colors.blossomInk : colors.inkMuted,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sounds & effects', style: textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            soundsOn
                                ? 'Opening chime, habit & completion sounds'
                                : 'Muted across the app',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: soundsOn,
                      onChanged: (value) => soundController!.setEnabled(value),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text('Appearance', style: textTheme.titleMedium),
            const SizedBox(height: 10),
            BotanicalCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined, size: 18),
                  ),
                ],
                selected: {themeController.mode},
                onSelectionChanged: (set) => themeController.setMode(set.first),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Archived habits (${archived.length})',
              style: textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 10),
            if (archived.isEmpty)
              BotanicalCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No archived habits. Archiving pauses a habit while keeping its history.',
                  style: textTheme.bodySmall,
                ),
              )
            else
              for (final habit in archived) ...[
                BotanicalCard(
                  borderRadius: 20,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Icon(habit.icon, size: 20, color: colors.inkMuted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          habit.title,
                          style: textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () => habitController.toggleArchive(habit),
                        child: const Text('Restore'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 24),
            PebbleGradientButton(
              onPressed: () => _lockWithPin(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 19),
                  const SizedBox(width: 8),
                  Text(hasPin ? 'Lock app' : 'Set PIN & lock app'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PebbleTapScale(
              child: OutlinedButton.icon(
                onPressed: () => _confirmSignOut(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Sign out & unlink this device'),
              ),
            ),
          ],
        );
      },
    );
  }
}
