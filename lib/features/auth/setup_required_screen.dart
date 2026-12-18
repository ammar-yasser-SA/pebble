import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/mascot_header.dart';

/// Displayed when `SUPABASE_URL` or `SUPABASE_ANON_KEY` wasn't passed at launch.
/// Keeps credentials out of source files while guiding quick local setup.
class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key});

  static const _runCommand =
      'flutter run --dart-define-from-file=.env.json';

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MascotHeader(
                    title: 'Connect your Supabase project',
                    subtitle:
                        'Happits stores your account, habits, and check-ins in Supabase. Add your project keys to start.',
                    imageHeight: 176,
                  ),
                  const SizedBox(height: 20),
                  BotanicalCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Setup checklist', style: textTheme.titleMedium),
                        const SizedBox(height: 12),
                        const _SetupStep(
                          step: '1',
                          text:
                              'Run supabase/migrations/20261218000000_init_happits.sql in your Supabase SQL Editor.',
                        ),
                        const SizedBox(height: 10),
                        const _SetupStep(
                          step: '2',
                          text:
                              'Copy .env.example.json to .env.json and paste your SUPABASE_URL and SUPABASE_ANON_KEY.',
                        ),
                        const SizedBox(height: 10),
                        const _SetupStep(
                          step: '3',
                          text: 'Launch the app with:',
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: SelectableText(
                                  _runCommand,
                                  style: textTheme.bodySmall?.copyWith(
                                    fontFamily: 'monospace',
                                    color: colors.ink,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy command',
                                onPressed: () async {
                                  await Clipboard.setData(
                                    const ClipboardData(text: _runCommand),
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Run command copied.'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.step, required this.text});

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.sageWash,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            step,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: colors.ink),
          ),
        ),
      ],
    );
  }
}
