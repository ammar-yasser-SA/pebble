import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../shared/widgets/botanical_card.dart';
import '../../shared/widgets/mascot_header.dart';
import '../../state/app_controllers.dart';

/// Shown automatically when the user returns via a Supabase password-reset deep link.
class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({
    super.key,
    required this.authController,
  });

  final AuthController authController;

  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await widget.authController.updatePassword(_passwordCtrl.text);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated.')),
      );
    }
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'(?=.*[A-Za-z])(?=.*\d)').hasMatch(v)) {
      return 'Include at least one letter and one number.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.authController,
          builder: (context, _) {
            final auth = widget.authController;
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const HappitsWordmark(),
                      const SizedBox(height: 18),
                      Text(
                        'Set a new password',
                        style: textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Choose a strong password for your account.',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      if (auth.error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.blossomWash,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            auth.error!,
                            style: textTheme.bodySmall
                                ?.copyWith(color: colors.ink),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      BotanicalCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('New password', style: textTheme.titleSmall),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _passwordCtrl,
                                enabled: !auth.isBusy,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: '8+ chars with letters & numbers',
                                  suffixIcon: IconButton(
                                    tooltip: _obscure
                                        ? 'Show password'
                                        : 'Hide password',
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                validator: _validatePassword,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Confirm password',
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _confirmCtrl,
                                enabled: !auth.isBusy,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: const InputDecoration(
                                  hintText: 'Re-enter new password',
                                ),
                                validator: (v) {
                                  if ((v ?? '') != _passwordCtrl.text) {
                                    return 'Passwords do not match.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: auth.isBusy ? null : _submit,
                                child: auth.isBusy
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimary,
                                        ),
                                      )
                                    : const Text('Update password'),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: auth.isBusy
                                    ? null
                                    : auth.cancelPasswordRecovery,
                                child: const Text('Cancel'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
