import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/services/pin_vault.dart';
import '../../core/theme/app_palette.dart';
import '../../shared/widgets/mascot_header.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../state/app_controllers.dart';

enum _AuthStep { welcome, credentials }

enum _AuthMode { signIn, signUp, pin }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authController,
    this.connectivityController,
  });

  final AuthController authController;
  final ConnectivityController? connectivityController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();

  _AuthStep _step = _AuthStep.welcome;
  _AuthMode _mode = _AuthMode.signIn;
  bool _obscurePassword = true;
  bool _obscurePin = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _pinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  void _openCredentials({_AuthMode? mode}) {
    widget.authController.clearMessages();
    final isOffline = widget.connectivityController != null &&
        !widget.connectivityController!.isOnline;
    final hasSavedPin = widget.authController.hasSavedPinAccounts;

    // Pre-fill last saved email for faster PIN unlock.
    if (_emailCtrl.text.trim().isEmpty && hasSavedPin) {
      _emailCtrl.text = widget.authController.savedPinAccounts.first.email;
    }

    setState(() {
      _step = _AuthStep.credentials;
      if (mode != null) {
        _mode = mode;
      } else if (isOffline && hasSavedPin) {
        _mode = _AuthMode.pin;
      } else {
        _mode = _AuthMode.signIn;
      }
    });
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    widget.authController.clearMessages();
    if (mode == _AuthMode.pin &&
        _emailCtrl.text.trim().isEmpty &&
        widget.authController.hasSavedPinAccounts) {
      _emailCtrl.text = widget.authController.savedPinAccounts.first.email;
    }
    setState(() => _mode = mode);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    if (_mode == _AuthMode.pin) {
      await widget.authController.unlockWithPin(
        email: _emailCtrl.text,
        pin: _pinCtrl.text,
      );
      return;
    }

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
        pin: _pinCtrl.text,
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

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? _validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email address.';
    if (!_emailPattern.hasMatch(v)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter your password.';
    if (_mode == _AuthMode.signUp) {
      if (v.length < 8) {
        return 'Use at least 8 characters.';
      }
      if (!RegExp(r'(?=.*[A-Za-z])(?=.*\d)').hasMatch(v)) {
        return 'Include at least one letter and one number.';
      }
    }
    return null;
  }

  String? _validatePin(String? value) {
    final v = (value ?? '').trim();
    if (!PinCrypto.isValidPin(v)) {
      return 'Enter a 4-digit PIN.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    final listenables = <Listenable>[
      widget.authController,
      if (widget.connectivityController != null) widget.connectivityController!,
    ];

    return Scaffold(
      body: PebbleBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: Listenable.merge(listenables),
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
      ),
    );
  }

  Widget _buildWelcome(BuildContext context, HappitsColors colors) {
    final textTheme = Theme.of(context).textTheme;
    final screenH = MediaQuery.sizeOf(context).height;
    final mascotH = (screenH * 0.36).clamp(210.0, 320.0);
    final isOffline = widget.connectivityController != null &&
        !widget.connectivityController!.isOnline;
    final hasSavedPin = widget.authController.hasSavedPinAccounts;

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
                      PebbleGradientButton(
                        onPressed: () => _openCredentials(
                          mode: (isOffline && hasSavedPin)
                              ? _AuthMode.pin
                              : _AuthMode.signIn,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              (isOffline && hasSavedPin)
                                  ? 'Unlock with PIN'
                                  : 'Get started',
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
                      if (hasSavedPin && !isOffline) ...[
                        const SizedBox(height: 12),
                        PebbleTapScale(
                          haptic: true,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _openCredentials(mode: _AuthMode.pin),
                            icon: const Icon(Icons.pin_outlined, size: 19),
                            label: const Text('Unlock with 4-digit PIN'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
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
    final isPinMode = _mode == _AuthMode.pin;
    final isOffline = widget.connectivityController != null &&
        !widget.connectivityController!.isOnline;
    final showPinTab = auth.hasSavedPinAccounts || isOffline || isPinMode;
    final screenH = MediaQuery.sizeOf(context).height;
    final mascotH = (screenH * 0.22).clamp(140.0, 200.0);

    final heading = switch (_mode) {
      _AuthMode.signUp => 'Make it yours',
      _AuthMode.pin => 'Unlock with PIN',
      _AuthMode.signIn => 'Welcome back',
    };
    final subtitle = switch (_mode) {
      _AuthMode.signUp =>
        'Create your account and a 4-digit PIN so you can unlock even without Wi-Fi.',
      _AuthMode.pin =>
        'Enter your 4-digit PIN to open your saved habits offline. Changes sync when Wi-Fi returns.',
      _AuthMode.signIn =>
        'Sign in to check off today’s habits and track your progress.',
    };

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
                            heading,
                            style: textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 18),
                          _AuthModeToggle(
                            mode: _mode,
                            showPinTab: showPinTab,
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
                          if (isPinMode && auth.savedPinAccounts.length > 1) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (final acc in auth.savedPinAccounts)
                                  ActionChip(
                                    label: Text(acc.email),
                                    onPressed: () => setState(
                                      () => _emailCtrl.text = acc.email,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          if (!isPinMode) ...[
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
                              textInputAction: isSignUp
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              autofillHints: isSignUp
                                  ? const [AutofillHints.newPassword]
                                  : const [AutofillHints.password],
                              onFieldSubmitted: isSignUp ? null : (_) => _submit(),
                              decoration: InputDecoration(
                                hintText: isSignUp
                                    ? '8+ chars with letters & numbers'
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
                          ],
                          if (isSignUp || isPinMode) ...[
                            const SizedBox(height: 14),
                            Text(
                              isSignUp
                                  ? 'Create a 4-digit offline PIN'
                                  : '4-digit PIN',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _pinCtrl,
                              enabled: !auth.isBusy,
                              obscureText: _obscurePin,
                              keyboardType: TextInputType.number,
                              textInputAction: isSignUp
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              onFieldSubmitted:
                                  isPinMode ? (_) => _submit() : null,
                              decoration: InputDecoration(
                                hintText: '4 digits (e.g. 2486)',
                                suffixIcon: IconButton(
                                  tooltip: _obscurePin ? 'Show PIN' : 'Hide PIN',
                                  onPressed: () => setState(
                                    () => _obscurePin = !_obscurePin,
                                  ),
                                  icon: Icon(
                                    _obscurePin
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                ),
                              ),
                              validator: _validatePin,
                            ),
                          ],
                          if (isSignUp) ...[
                            const SizedBox(height: 14),
                            Text('Confirm PIN', style: textTheme.titleSmall),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _confirmPinCtrl,
                              enabled: !auth.isBusy,
                              obscureText: _obscurePin,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              onFieldSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(
                                hintText: 'Re-enter 4 digits',
                              ),
                              validator: (value) {
                                if ((value ?? '').trim() !=
                                    _pinCtrl.text.trim()) {
                                  return 'PINs do not match.';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 22),
                          PebbleGradientButton(
                            onPressed: auth.isBusy ? null : _submit,
                            child: auth.isBusy
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppPalette.darkCanvas
                                          : Colors.white,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        switch (_mode) {
                                          _AuthMode.signUp => 'Create profile',
                                          _AuthMode.pin => 'Unlock account',
                                          _AuthMode.signIn => 'Sign in',
                                        },
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                          ),
                          if (isOffline && !isPinMode && auth.hasSavedPinAccounts) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: auth.isBusy
                                  ? null
                                  : () => _switchMode(_AuthMode.pin),
                              icon: const Icon(Icons.pin_outlined, size: 19),
                              label: const Text('Unlock offline with PIN'),
                            ),
                          ],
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
    required this.showPinTab,
    required this.onChanged,
  });

  final _AuthMode mode;
  final bool showPinTab;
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: showPinTab ? 13 : 14,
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
          buildOption(_AuthMode.signUp, 'Create'),
          if (showPinTab) buildOption(_AuthMode.pin, 'PIN'),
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
        : colors.sageInk;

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
