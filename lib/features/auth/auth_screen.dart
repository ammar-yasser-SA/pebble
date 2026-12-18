import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/services/pin_vault.dart';
import '../../core/theme/app_palette.dart';
import '../../shared/widgets/mascot_header.dart';
import '../../shared/widgets/pebble_motion.dart';
import '../../state/app_controllers.dart';

enum _AuthStep { welcome, credentials }

enum _AuthMode { pin, signUp, linkEmail }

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

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();
  final _pinFocusNode = FocusNode();

  late final AnimationController _shakeCtrl;

  _AuthStep _step = _AuthStep.welcome;
  _AuthMode _mode = _AuthMode.signUp;
  bool _obscurePassword = true;
  bool _obscurePin = true;
  String? _selectedPinEmail;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _syncInitialStateFromVault();
    widget.authController.addListener(_onAuthChanged);
  }

  void _syncInitialStateFromVault() {
    final preferLink = widget.authController.consumePreferLinkEmail();
    final accounts = widget.authController.savedPinAccounts;
    if (preferLink) {
      if (accounts.isNotEmpty) {
        _emailCtrl.text =
            widget.authController.user?.email ?? accounts.first.email;
      }
      _step = _AuthStep.credentials;
      _mode = _AuthMode.linkEmail;
    } else if (accounts.isNotEmpty) {
      final preferred = widget.authController.user?.email;
      final match = accounts.where(
        (r) =>
            preferred != null &&
            r.email.toLowerCase() == preferred.toLowerCase(),
      );
      _selectedPinEmail ??=
          match.isNotEmpty ? match.first.email : accounts.first.email;
      _step = _AuthStep.credentials;
      _mode = _AuthMode.pin;
    } else {
      _step = _AuthStep.welcome;
      _mode = _AuthMode.signUp;
    }
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final accounts = widget.authController.savedPinAccounts;
    if (accounts.isNotEmpty && _selectedPinEmail == null) {
      setState(() {
        _selectedPinEmail = accounts.first.email;
        if (_step == _AuthStep.welcome) {
          _step = _AuthStep.credentials;
          _mode = _AuthMode.pin;
        }
      });
    } else if (accounts.isEmpty && _mode == _AuthMode.pin) {
      setState(() {
        _selectedPinEmail = null;
        _mode = _AuthMode.signUp;
      });
    }
  }

  @override
  void dispose() {
    widget.authController.removeListener(_onAuthChanged);
    _shakeCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _pinCtrl.dispose();
    _confirmPinCtrl.dispose();
    _pinFocusNode.dispose();
    super.dispose();
  }

  void _openCredentials({_AuthMode? mode}) {
    widget.authController.clearMessages();
    final accounts = widget.authController.savedPinAccounts;
    if (_selectedPinEmail == null && accounts.isNotEmpty) {
      _selectedPinEmail = accounts.first.email;
    }
    _pinCtrl.clear();
    _confirmPinCtrl.clear();

    setState(() {
      _step = _AuthStep.credentials;
      if (mode != null) {
        _mode = mode;
      } else if (accounts.isNotEmpty) {
        _mode = _AuthMode.pin;
      } else {
        _mode = _AuthMode.signUp;
      }
    });
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    widget.authController.clearMessages();
    _pinCtrl.clear();
    _confirmPinCtrl.clear();
    if (mode == _AuthMode.pin &&
        _selectedPinEmail == null &&
        widget.authController.hasSavedPinAccounts) {
      _selectedPinEmail = widget.authController.savedPinAccounts.first.email;
    }
    setState(() => _mode = mode);
  }

  Future<void> _submitPinUnlock([String? pinOverride]) async {
    final pin = (pinOverride ?? _pinCtrl.text).trim();
    final targetEmail = _selectedPinEmail ??
        (widget.authController.hasSavedPinAccounts
            ? widget.authController.savedPinAccounts.first.email
            : '');

    if (!PinCrypto.isValidPin(pin) || targetEmail.isEmpty) {
      _triggerShake();
      return;
    }

    FocusScope.of(context).unfocus();
    final ok = await widget.authController.unlockWithPin(
      email: targetEmail,
      pin: pin,
    );
    if (!ok && mounted) {
      HapticFeedback.heavyImpact();
      _pinCtrl.clear();
      _triggerShake();
    }
  }

  void _triggerShake() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _shakeCtrl.forward(from: 0);
  }

  Future<void> _submit() async {
    if (_mode == _AuthMode.pin) {
      await _submitPinUnlock();
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    if (_mode == _AuthMode.linkEmail) {
      await widget.authController.signIn(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        devicePin: _pinCtrl.text,
      );
      return;
    }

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
      setState(() => _mode = _AuthMode.linkEmail);
    }
  }

  Future<void> _openPasswordReset() async {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Reset password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your email and we’ll send a reset link from Supabase.',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: resetEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: () async {
                final mail = resetEmailCtrl.text.trim();
                if (!mail.contains('@')) return;
                final ok = await widget.authController.sendPasswordReset(mail);
                if (ctx.mounted) Navigator.of(ctx).pop(ok);
              },
              child: const Text('Send link'),
            ),
          ],
        );
      },
    );
    resetEmailCtrl.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check your inbox for the reset link.')),
      );
    }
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
                        'Create your profile with a 4-digit PIN bound to this device — unlock anytime, online or offline.',
                        style: textTheme.bodyLarge
                            ?.copyWith(color: colors.inkMuted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      PebbleGradientButton(
                        onPressed: () => _openCredentials(
                          mode: hasSavedPin ? _AuthMode.pin : _AuthMode.signUp,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              hasSavedPin ? 'Unlock with PIN' : 'Get started',
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () =>
                            _openCredentials(mode: _AuthMode.linkEmail),
                        child: Text(
                          'Already have an account? Link with email',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.blossomInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.phonelink_lock_rounded,
                            size: 14,
                            color: colors.inkMuted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Device-locked PIN · Synced with Supabase',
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
    final isPinMode = _mode == _AuthMode.pin;
    final isSignUp = _mode == _AuthMode.signUp;
    final isLinkEmail = _mode == _AuthMode.linkEmail;
    final hasSavedAccounts = auth.hasSavedPinAccounts;
    final screenH = MediaQuery.sizeOf(context).height;
    final mascotH = (screenH * 0.21).clamp(132.0, 190.0);

    final heading = switch (_mode) {
      _AuthMode.pin => 'Welcome back',
      _AuthMode.signUp => 'Create your account',
      _AuthMode.linkEmail => 'Link existing account',
    };
    final subtitle = switch (_mode) {
      _AuthMode.pin =>
        'Enter your 4-digit device PIN to unlock — works both online and offline.',
      _AuthMode.signUp =>
        'Register with your email and choose a 4-digit PIN that unlocks this device only.',
      _AuthMode.linkEmail =>
        'Verify your email once on this device and set a 4-digit device PIN for future logins.',
    };

    return Column(
      key: const ValueKey('credentials'),
      children: [
        Stack(
          children: [
            MascotStage(height: mascotH, showWordmark: isPinMode),
            if (!hasSavedAccounts || isLinkEmail)
              Positioned(
                left: 8,
                top: 4,
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: auth.isBusy
                      ? null
                      : () {
                          if (isLinkEmail && hasSavedAccounts) {
                            _switchMode(_AuthMode.pin);
                          } else {
                            setState(() => _step = _AuthStep.welcome);
                          }
                        },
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
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Form(
                    key: _formKey,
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
                        if (hasSavedAccounts && !isLinkEmail) ...[
                          _ModeSwitch(
                            mode: _mode,
                            onChanged: _switchMode,
                          ),
                          const SizedBox(height: 18),
                        ],
                        if (auth.error != null) ...[
                          _StatusBanner(
                            message: auth.error!,
                            isError: true,
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (auth.infoMessage != null) ...[
                          _StatusBanner(
                            message: auth.infoMessage!,
                            isError: false,
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (isPinMode)
                          _buildPinUnlockSection(context, colors, auth)
                        else
                          _buildEmailAndPinForm(
                            context,
                            colors,
                            auth,
                            isSignUp: isSignUp,
                            isLinkEmail: isLinkEmail,
                          ),
                      ],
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

  Widget _buildPinUnlockSection(
    BuildContext context,
    HappitsColors colors,
    AuthController auth,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final accounts = auth.savedPinAccounts;
    final selectedEmail = _selectedPinEmail ??
        (accounts.isNotEmpty ? accounts.first.email : '');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (accounts.length == 1) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.blossomWash,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    (accounts.first.displayName.isNotEmpty
                            ? accounts.first.displayName
                            : accounts.first.email)
                        .substring(0, 1)
                        .toUpperCase(),
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.blossomInk,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        accounts.first.displayName.isNotEmpty
                            ? accounts.first.displayName
                            : accounts.first.email.split('@').first,
                        style: textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        accounts.first.email,
                        style: textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.phonelink_lock_rounded,
                  size: 18,
                  color: colors.sageInk,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ] else if (accounts.length > 1) ...[
          Text('Saved accounts on this device', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final acc in accounts)
                ChoiceChip(
                  label: Text(
                    acc.displayName.isNotEmpty
                        ? '${acc.displayName} (${acc.email.split('@').first})'
                        : acc.email,
                  ),
                  selected:
                      selectedEmail.toLowerCase() == acc.email.toLowerCase(),
                  onSelected: (_) => setState(() {
                    _selectedPinEmail = acc.email;
                    _pinCtrl.clear();
                    widget.authController.clearMessages();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        AnimatedBuilder(
          animation: _shakeCtrl,
          builder: (context, child) {
            final dx = math.sin(_shakeCtrl.value * math.pi * 4) *
                (1 - _shakeCtrl.value) *
                12;
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: _FourBoxPinInput(
            controller: _pinCtrl,
            focusNode: _pinFocusNode,
            enabled: !auth.isBusy,
            isDark: isDark,
            onCompleted: (pin) => _submitPinUnlock(pin),
          ),
        ),
        const SizedBox(height: 20),
        PebbleGradientButton(
          onPressed: auth.isBusy ? null : () => _submitPinUnlock(),
          child: auth.isBusy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: isDark ? AppPalette.darkCanvas : Colors.white,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Unlock'),
                    SizedBox(width: 8),
                    Icon(Icons.lock_open_rounded, size: 19),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: auth.isBusy ? null : () => _switchMode(_AuthMode.linkEmail),
          child: Text(
            'Link another existing email on this device',
            style: textTheme.bodySmall?.copyWith(
              color: colors.blossomInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailAndPinForm(
    BuildContext context,
    HappitsColors colors,
    AuthController auth, {
    required bool isSignUp,
    required bool isLinkEmail,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSignUp) ...[
          Text('First name', style: textTheme.titleSmall),
          const SizedBox(height: 7),
          TextFormField(
            controller: _nameCtrl,
            enabled: !auth.isBusy,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'Your name'),
            validator: (value) {
              if (!isSignUp) return null;
              if ((value ?? '').trim().length < 2) {
                return 'Please enter at least 2 characters.';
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
          autocorrect: false,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: 'you@example.com'),
          validator: (value) {
            final v = (value ?? '').trim();
            if (v.isEmpty) return 'Enter your email address.';
            if (!v.contains('@') || !v.contains('.')) {
              return 'Enter a valid email address.';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Text('Password', style: textTheme.titleSmall)),
            if (isLinkEmail)
              GestureDetector(
                onTap: auth.isBusy ? null : _openPasswordReset,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Forgot?',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.blossomInk,
                      fontWeight: FontWeight.w700,
                    ),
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
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: isSignUp ? '8+ chars with letters & numbers' : '••••••••',
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
              ),
            ),
          ),
          validator: (value) {
            final v = value ?? '';
            if (v.isEmpty) return 'Enter your password.';
            if (isSignUp) {
              if (v.length < 8) return 'Use at least 8 characters.';
              if (!RegExp(r'[A-Za-z]').hasMatch(v) ||
                  !RegExp(r'\d').hasMatch(v)) {
                return 'Include both a letter and a number.';
              }
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        Text(
          isSignUp ? 'Device 4-digit PIN' : 'Set 4-digit PIN for this device',
          style: textTheme.titleSmall,
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: _pinCtrl,
          enabled: !auth.isBusy,
          obscureText: _obscurePin,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: InputDecoration(
            hintText: '4 digits (locked to this device)',
            suffixIcon: IconButton(
              tooltip: _obscurePin ? 'Show PIN' : 'Hide PIN',
              onPressed: () => setState(() => _obscurePin = !_obscurePin),
              icon: Icon(
                _obscurePin
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
              ),
            ),
          ),
          validator: (value) {
            if (!PinCrypto.isValidPin(value ?? '')) {
              return 'Enter a 4-digit numeric PIN.';
            }
            return null;
          },
        ),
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
            if ((value ?? '').trim() != _pinCtrl.text.trim()) {
              return 'PINs do not match.';
            }
            return null;
          },
        ),
        const SizedBox(height: 22),
        PebbleGradientButton(
          onPressed: auth.isBusy ? null : _submit,
          child: auth.isBusy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: isDark ? AppPalette.darkCanvas : Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(isSignUp ? 'Create profile' : 'Link this device'),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 19),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        if (isSignUp)
          TextButton(
            onPressed: auth.isBusy
                ? null
                : () => _switchMode(_AuthMode.linkEmail),
            child: Text(
              'Already have an account? Link with email',
              style: textTheme.bodySmall?.copyWith(
                color: colors.blossomInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else
          TextButton(
            onPressed: auth.isBusy
                ? null
                : () => _switchMode(
                      auth.hasSavedPinAccounts
                          ? _AuthMode.pin
                          : _AuthMode.signUp,
                    ),
            child: Text(
              auth.hasSavedPinAccounts
                  ? 'Back to 4-digit PIN login'
                  : 'Create a new account instead',
              style: textTheme.bodySmall?.copyWith(
                color: colors.blossomInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

/// 4 visual rounded PIN boxes backed by a real numeric TextField for full
/// keyboard, paste, accessibility, and auto-submit on the 4th digit.
class _FourBoxPinInput extends StatelessWidget {
  const _FourBoxPinInput({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.isDark,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool isDark;
  final ValueChanged<String> onCompleted;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;

    return GestureDetector(
      onTap: enabled ? () => focusNode.requestFocus() : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Keep TextField focusable & testable while hiding its visual decoration
          Opacity(
            opacity: 0.01,
            child: SizedBox(
              height: 66,
              child: TextField(
                key: const ValueKey('device_pin_field'),
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofocus: false,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: (value) {
                  if (value.length == 4) {
                    onCompleted(value);
                  }
                },
                onSubmitted: (value) {
                  if (value.length == 4) onCompleted(value);
                },
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final len = value.text.length;
              return IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        curve: Curves.easeOutCubic,
                        width: 62,
                        height: 66,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: i == len
                                ? colors.blossomInk
                                : i < len
                                    ? colors.blossomInk.withValues(alpha: 0.55)
                                    : colors.border,
                            width: i == len ? 2.2 : 1.4,
                          ),
                          boxShadow: i == len
                              ? [
                                  BoxShadow(
                                    color: colors.blossomInk
                                        .withValues(alpha: isDark ? 0.28 : 0.16),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: AnimatedScale(
                          scale: i < len ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.mode,
    required this.onChanged,
  });

  final _AuthMode mode;
  final ValueChanged<_AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.happitsColors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _Tab(
            label: 'PIN',
            selected: mode == _AuthMode.pin,
            onTap: () => onChanged(_AuthMode.pin),
          ),
          _Tab(
            label: 'Create account',
            selected: mode == _AuthMode.signUp,
            onTap: () => onChanged(_AuthMode.signUp),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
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
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? colors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              color: selected ? colors.ink : colors.inkMuted,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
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
    final scheme = Theme.of(context).colorScheme;
    final fg = isError ? scheme.error : colors.sageInk;
    final bg = isError
        ? scheme.error.withValues(alpha: 0.10)
        : colors.sageWash;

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
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.ink, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
