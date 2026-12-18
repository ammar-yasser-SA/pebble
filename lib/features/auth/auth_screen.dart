import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../shared/widgets/mascot_header.dart';
import '../../state/app_controllers.dart';

enum _AuthStep { welcome, credentials }

enum _AuthMode { signIn, signUp }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authController,
    this.onEnterDemo,
  });

  final AuthController authController;
  final VoidCallback? onEnterDemo;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  _AuthStep _step = _AuthStep.welcome;
  _AuthMode _mode = _AuthMode.signIn;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _openCredentials({_AuthMode? mode}) {
    widget.authController.clearMessages();
    setState(() {
      _step = _AuthStep.credentials;
      if (mode != null) _mode = mode;
    });
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    widget.authController.clearMessages();
    setState(() => _mode = mode);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    if (_mode == _AuthMode.signIn) {
      await widget.authController.signIn(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
    } else {
      final ok = await widget.authController.signUp(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        displayName: _nameCtrl.text,
      );
      if (ok &&
          mounted &&
          !widget.authController.isSignedIn &&
          widget.authController.infoMessage != null) {
        setState(() => _mode = _AuthMode.signIn);
      }
    }
  }

  Future<void> _openPasswordReset() async {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final resetKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + 24,
          ),
          child: Form(
            key: resetKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Reset password',
                  style: Theme.of(sheetCtx).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your email and we will send a recovery link.',
                  style: Theme.of(sheetCtx).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: resetEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    hintText: 'you@example.com',
                  ),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    if (!resetKey.currentState!.validate()) return;
                    Navigator.of(sheetCtx).pop();
                    await widget.authController
                        .sendPasswordReset(resetEmailCtrl.text);
                  },
                  child: const Text('Send reset link'),
                ),
              ],
            ),
          ),
        );
      },
    );
    resetEmailCtrl.dispose();
  }

  String? _validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email address.';
    if (!v.contains('@') || !v.contains('.')) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter your password.';
    if (_mode == _AuthMode.signUp && v.length < 6) {
      return 'Use at least 6 characters.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: isDark ? colors.canvas : Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: widget.authController,
          builder: (context, _) {
            return AnimatedSwitcher(
              duration: disableMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              child: _step == _AuthStep.welcome
                  ? _buildWelcome(context, colors)
                  : _buildCredentials(context, colors),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWelcome(BuildContext context, HappitsColors colors) {
    final textTheme = Theme.of(context).textTheme;
    final screenH = MediaQuery.sizeOf(context).height;
    final mascotH = (screenH * 0.36).clamp(210.0, 320.0);

    return Column(
      key: const ValueKey('welcome'),
      children: [
        MascotStage(height: mascotH, showWordmark: true),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? colors.surface
                  : colors.canvas,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(34)),
              border: Theme.of(context).brightness == Brightness.dark
                  ? Border(top: BorderSide(color: colors.border))
                  : null,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 32, 26, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'One small habit\nat a time.',
                        style: textTheme.displaySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Choose a routine, check in each day,\nand see what sticks.',
                        style: textTheme.bodyLarge
                            ?.copyWith(color: colors.inkMuted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      FilledButton(
                        onPressed: () =>
                            _openCredentials(mode: _AuthMode.signIn),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Get started'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (widget.onEnterDemo != null) ...[
                        OutlinedButton.icon(
                          onPressed: widget.onEnterDemo,
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: const Text('Try interactive demo'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: colors.inkMuted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Synced privately with Supabase',
                              style: textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCredentials(BuildContext context, HappitsColors colors) {
    final textTheme = Theme.of(context).textTheme;
    final auth = widget.authController;
    final isSignUp = _mode == _AuthMode.signUp;
    final screenH = MediaQuery.sizeOf(context).height;
    final mascotH = (screenH * 0.23).clamp(145.0, 210.0);

    return Column(
      key: const ValueKey('credentials'),
      children: [
        Stack(
          children: [
            MascotStage(height: mascotH),
            Positioned(
              left: 8,
              top: 4,
              child: IconButton(
                tooltip: 'Back',
                onPressed: auth.isBusy
                    ? null
                    : () => setState(() => _step = _AuthStep.welcome),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? colors.ink
                      : AppPalette.forestInk,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? colors.surface
                  : colors.canvas,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(34)),
              border: Theme.of(context).brightness == Brightness.dark
                  ? Border(top: BorderSide(color: colors.border))
                  : null,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            isSignUp ? 'Make it yours' : 'Welcome back',
                            style: textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isSignUp
                                ? 'Create a profile to save your daily routines and streaks.'
                                : 'Sign in to check off today’s habits and track your progress.',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 18),
                          _AuthModeToggle(
                            mode: _mode,
                            onChanged: auth.isBusy ? null : _switchMode,
                          ),
                          if (auth.error != null) ...[
                            const SizedBox(height: 14),
                            _StatusBanner(message: auth.error!, isError: true),
                          ],
                          if (auth.infoMessage != null) ...[
                            const SizedBox(height: 14),
                            _StatusBanner(
                              message: auth.infoMessage!,
                              isError: false,
                            ),
                          ],
                          const SizedBox(height: 18),
                          if (isSignUp) ...[
                            Text('First name', style: textTheme.titleSmall),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _nameCtrl,
                              enabled: !auth.isBusy,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.givenName],
                              decoration: const InputDecoration(
                                hintText: 'Your name',
                              ),
                              validator: (value) {
                                if (!isSignUp) return null;
                                if ((value ?? '').trim().isEmpty) {
                                  return 'Enter your first name.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                          ],
                          Text('Email', style: textTheme.titleSmall),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _emailCtrl,
                            enabled: !auth.isBusy,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              hintText: 'you@example.com',
                            ),
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Password',
                                  style: textTheme.titleSmall,
                                ),
                              ),
                              if (!isSignUp)
                                GestureDetector(
                                  onTap:
                                      auth.isBusy ? null : _openPasswordReset,
                                  child: Text(
                                    'Forgot?',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.blossomInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _passwordCtrl,
                            enabled: !auth.isBusy,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: isSignUp
                                ? const [AutofillHints.newPassword]
                                : const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: isSignUp
                                  ? 'At least 6 characters'
                                  : 'Enter your password',
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                              ),
                            ),
                            validator: _validatePassword,
                          ),
                          const SizedBox(height: 22),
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
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        isSignUp
                                            ? 'Create profile'
                                            : 'Sign in',
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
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
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthModeToggle extends StatelessWidget {
  const _AuthModeToggle({
    required this.mode,
    required this.onChanged,
  });

  final _AuthMode mode;
  final ValueChanged<_AuthMode>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    Widget buildOption(_AuthMode target, String label) {
      final selected = mode == target;
      return Expanded(
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(target),
          child: AnimatedContainer(
            duration: disableMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: selected ? Border.all(color: colors.border) : null,
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: selected ? colors.ink : colors.inkMuted,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          buildOption(_AuthMode.signIn, 'Sign in'),
          buildOption(_AuthMode.signUp, 'Create account'),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final bg = isError ? colors.blossomWash : colors.sageWash;
    final fg = isError
        ? Theme.of(context).colorScheme.error
        : AppPalette.sageAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 19,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
