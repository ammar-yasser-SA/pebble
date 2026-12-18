import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../state/app_controllers.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.authController,
    required this.habitController,
    required this.themeController,
    this.isDemoMode = false,
  });

  final AuthController authController;
  final HabitController habitController;
  final ThemeController themeController;
  final bool isDemoMode;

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

  Future<void> _confirmSignOut(BuildContext context) async {
    if (isDemoMode) {
      habitController.clear();
      await authController.signOut();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your habits stay safely synced in Supabase and will be waiting when you sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      habitController.clear();
      await authController.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.happitsColors;

    return ListenableBuilder(
      listenable:
          Listenable.merge([authController, habitController, themeController]),
      builder: (context, _) {
        final user = authController.user;
        final archived = habitController.archivedHabits;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 128),
          children: [
            Text('Profile', style: textTheme.headlineMedium),
            const SizedBox(height: 16),
            BotanicalCard(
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
                        color: Theme.of(context).colorScheme.primary,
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
                          isDemoMode
                              ? 'Demo mode — sample data stays on device'
                              : (user?.email ?? ''),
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
            const SizedBox(height: 20),
            Text('Appearance', style: textTheme.titleMedium),
            const SizedBox(height: 10),
            BotanicalCard(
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
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No archived habits. Archiving pauses a habit while keeping its history.',
                  style: textTheme.bodySmall,
                ),
              )
            else
              for (final habit in archived) ...[
                BotanicalCard(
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
            OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(isDemoMode ? 'Exit demo & sign in' : 'Sign out'),
            ),
          ],
        );
      },
    );
  }
}
