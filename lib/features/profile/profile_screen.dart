import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/pin_vault.dart';
import '../../core/services/sound_effects_service.dart';
import '../../core/theme/app_palette.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../state/app_controllers.dart';

/// Sleek titanium-glass Profile screen (Liquid Mercury & Chrome).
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
        title: const Text('Update name'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter a name.' : null,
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
                  ? 'Name updated.'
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
              ? 'Change 4-digit PIN'
              : 'Set 4-digit PIN',
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Unlocks Pebble on this phone — online and offline.',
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
                decoration: const InputDecoration(labelText: 'Confirm PIN'),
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
                  ? '4-digit PIN saved to this device.'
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
              ? 'You have $pending unsynced offline changes. They stay cached locally until you link your email again.'
              : hasPin
                  ? 'This signs out and removes your 4-digit PIN from this phone. Your habits stay safely synced in Supabase.'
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
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 128),
          children: [
            Text('Profile', style: textTheme.displaySmall),
            const SizedBox(height: 18),
            BotanicalCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      (user?.greetingName ?? 'P').substring(0, 1).toUpperCase(),
                      style: textTheme.titleLarge,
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
                    icon: Icon(Icons.edit_outlined, size: 19, color: colors.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            BotanicalCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.pin_outlined,
                    size: 20,
                    color: hasPin ? colors.accent : colors.inkMuted,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Device 4-digit PIN', style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          hasPin
                              ? (pending > 0
                                  ? 'Locked to this phone · $pending waiting to sync'
                                  : 'Locked to this phone · online & offline')
                              : 'Set a 4-digit PIN to unlock on this phone',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _configureOfflinePin(context),
                    child: Text(
                      hasPin ? 'Change' : 'Set PIN',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (pending > 0 || !hasLiveCloud) ...[
              const SizedBox(height: 12),
              BotanicalCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(
                      isSyncing
                          ? Icons.sync_rounded
                          : Icons.cloud_upload_outlined,
                      size: 20,
                      color: colors.accent,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cloud sync', style: textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            isSyncing
                                ? 'Syncing $pending ${pending == 1 ? 'change' : 'changes'}…'
                                : !hasLiveCloud
                                    ? (pending > 0
                                        ? '$pending ${pending == 1 ? 'change' : 'changes'} saved locally — link email to sync'
                                        : 'Local PIN mode — link email once to back up')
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
                        child: Text(
                          hasLiveCloud ? 'Sync' : 'Link',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (soundController != null) ...[
              const SizedBox(height: 12),
              BotanicalCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      soundsOn
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      size: 20,
                      color: soundsOn ? colors.accent : colors.inkMuted,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Liquid titanium sounds', style: textTheme.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            soundsOn
                                ? 'Opening swell, liquid merge & completion chimes'
                                : 'Muted across the app',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      activeTrackColor: colors.accent,
                      value: soundsOn,
                      onChanged: (value) => soundController!.setEnabled(value),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text('Appearance', style: textTheme.titleSmall),
            const SizedBox(height: 10),
            BotanicalCard(
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  _ThemeOption(
                    label: 'System',
                    selected: themeController.mode == ThemeMode.system,
                    onTap: () => themeController.setMode(ThemeMode.system),
                  ),
                  _ThemeOption(
                    label: 'Light',
                    selected: themeController.mode == ThemeMode.light,
                    onTap: () => themeController.setMode(ThemeMode.light),
                  ),
                  _ThemeOption(
                    label: 'Dark',
                    selected: themeController.mode == ThemeMode.dark,
                    onTap: () => themeController.setMode(ThemeMode.dark),
                  ),
                ],
              ),
            ),
            if (archived.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                'Archived (${archived.length})',
                style: textTheme.titleSmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 10),
              for (final habit in archived) ...[
                BotanicalCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Icon(habit.icon, size: 19, color: colors.inkMuted),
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
                        child: Text(
                          'Restore',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
            const SizedBox(height: 28),
            PebbleGradientButton(
              onPressed: () => _lockWithPin(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 18),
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

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? colors.surfaceMuted : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: selected ? colors.ink : colors.inkMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
