// Fantasy Mode: sign in or create an account (Firebase Auth, email + password).
import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.createAccount = false});
  final bool createAccount;
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

// Text buttons sit on the dark page background here, so they use the light colour.
final _linkStyle = TextButton.styleFrom(foregroundColor: AppColors.textPrimary);

class _SignInScreenState extends State<SignInScreen> {
  late bool _create = widget.createAccount;
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  String? _info;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = AppScope.read(context).auth;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      _create ? await auth.createAccount(email, _password.text) : await auth.signIn(email, _password.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email first, then tap "Forgot password?".');
      return;
    }
    try {
      await AppScope.read(context).auth.sendPasswordReset(email);
      setState(() {
        _error = null;
        _info = 'If an account exists for $email, a reset link has been sent.';
      });
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: _create ? 'Create account' : 'Sign in',
      children: [
        const Text(
          'Fantasy Mode needs an account so your teams and points are saved. '
          'Only your email is stored; no other personal details.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const Gap(Space.lg),
        TextField(
          key: const Key('email'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          style: const TextStyle(color: AppColors.textPrimary),
          cursorColor: AppColors.textPrimary,
          decoration: const InputDecoration(
            hintText: 'Email',
            prefixIcon: Icon(Icons.mail_outline_rounded, color: AppColors.textPrimary),
          ),
        ),
        const Gap(Space.md),
        TextField(
          key: const Key('password'),
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          style: const TextStyle(color: AppColors.textPrimary),
          cursorColor: AppColors.textPrimary,
          decoration: InputDecoration(
            hintText: _create ? 'Password (at least 6 characters)' : 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.textPrimary),
          ),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ...[
          const Gap(Space.md),
          Text(
            _error!,
            style: const TextStyle(color: AppColors.primaryText, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
        if (_info != null) ...[
          const Gap(Space.md),
          Text(_info!, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
        ],
        const Gap(Space.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_create ? 'Create account' : 'Sign in'),
        ),
        const Gap(Space.sm),
        TextButton(
          style: _linkStyle,
          onPressed: _busy
              ? null
              : () => setState(() {
                  _create = !_create;
                  _error = null;
                }),
          child: Text(_create ? 'I already have an account' : 'New here? Create an account'),
        ),
        if (!_create)
          TextButton(style: _linkStyle, onPressed: _busy ? null : _reset, child: const Text('Forgot password?')),
      ],
    );
  }
}
