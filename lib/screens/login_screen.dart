import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/language_toggle_button.dart';

enum _AuthMode { welcome, signIn, signUp }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _green = Color(0xFF047A43);
  static const Color _navy = Color(0xFF06183D);

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nicknameController = TextEditingController();

  _AuthMode _mode = _AuthMode.welcome;
  bool _passwordVisible = false;
  bool _forgotDialogOpen = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final success = _mode == _AuthMode.signUp
        ? await authProvider.signUpWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            nickname: _nicknameController.text.trim(),
          )
        : await authProvider.signInWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

    if (!mounted || success) return;
    _showError(authProvider.error ?? 'We could not sign you in.');
  }

  Future<void> _socialSignIn(Future<bool> Function() action) async {
    final authProvider = context.read<AuthProvider>();
    final success = await action();
    if (!mounted || success) return;
    _showError(
      authProvider.error ?? 'This sign-in method could not be completed.',
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    if (_forgotDialogOpen) return;
    _forgotDialogOpen = true;

    var email = _emailController.text.trim();
    final submitted = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Reset password'),
          content: TextFormField(
            initialValue: email,
            keyboardType: TextInputType.emailAddress,
            onChanged: (value) => email = value.trim(),
            decoration: const InputDecoration(
              labelText: 'Email address',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, email),
              child: const Text('Send'),
            ),
          ],
        );
      },
    ).whenComplete(() => _forgotDialogOpen = false);

    if (!mounted || submitted == null) return;
    if (!_isValidEmail(submitted)) {
      _showError('Please enter a valid email address.');
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.sendPasswordResetEmail(submitted);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Password reset email sent to $submitted.'
              : (authProvider.error ?? 'Password reset could not be sent.'),
        ),
        backgroundColor: success ? _green : Colors.red.shade500,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade500,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isBusy = authProvider.isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _mode == _AuthMode.welcome
              ? _buildWelcome(isBusy)
              : _buildEmailForm(isBusy),
        ),
      ),
    );
  }

  Widget _buildWelcome(bool isBusy) {
    return SingleChildScrollView(
      key: const ValueKey('welcome'),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerRight,
            child: LanguageToggleButton(),
          ),
          const SizedBox(height: 36),
          Center(
            child: Column(
              children: [
                Image.asset(
                  'assets/icons/logoearntab.png',
                  width: 82,
                  height: 82,
                ),
                const SizedBox(height: 14),
                const Text(
                  'EarnTab',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 44),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FBF9),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFE5F2EC)),
            ),
            child: Column(
              children: [
                Container(
                  height: 118,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _FeatureIcon(icon: Icons.payments_outlined),
                      _FeatureIcon(icon: Icons.calendar_month_outlined),
                      _FeatureIcon(icon: Icons.track_changes_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Track your summer earnings with less guesswork.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _navy,
                    fontSize: 31,
                    height: 1.12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Sign in once, finish your setup, and keep all of your shifts, goals, and profile data in one safe place.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 16,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          _SocialAuthButton(
            label: 'Continue with Apple',
            icon: Icons.apple,
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            enabled: !isBusy,
            onPressed: () =>
                _socialSignIn(context.read<AuthProvider>().signInWithApple),
          ),
          const SizedBox(height: 14),
          _SocialAuthButton(
            label: 'Continue with Google',
            iconText: 'G',
            backgroundColor: Colors.white,
            foregroundColor: _navy,
            borderColor: Colors.grey.shade200,
            enabled: !isBusy,
            onPressed: () =>
                _socialSignIn(context.read<AuthProvider>().signInWithGoogle),
          ),
          const SizedBox(height: 14),
          _PrimaryAuthButton(
            label: 'Continue with Email',
            loading: isBusy,
            onPressed: () => setState(() => _mode = _AuthMode.signUp),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: isBusy
                ? null
                : () => setState(() => _mode = _AuthMode.signIn),
            child: const Text.rich(
              TextSpan(
                text: 'Already have an account? ',
                style: TextStyle(color: Colors.black54),
                children: [
                  TextSpan(
                    text: 'Sign in',
                    style: TextStyle(
                      color: _green,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailForm(bool isBusy) {
    final isSignUp = _mode == _AuthMode.signUp;

    return SingleChildScrollView(
      key: ValueKey(_mode.name),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: isBusy
                      ? null
                      : () => setState(() => _mode = _AuthMode.welcome),
                  icon: const Icon(Icons.arrow_back_rounded, color: _green),
                ),
                const LanguageToggleButton(),
              ],
            ),
            const SizedBox(height: 30),
            Image.asset('assets/icons/logoearntab.png', width: 64, height: 64),
            const SizedBox(height: 18),
            Text(
              isSignUp ? 'Create your EarnTab account' : 'Welcome back',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navy,
                fontSize: 32,
                height: 1.12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isSignUp
                  ? 'Use email and password, then complete your profile setup.'
                  : 'Sign in with your existing email and password.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 34),
            if (isSignUp) ...[
              _AuthTextField(
                controller: _nicknameController,
                label: 'Username',
                icon: Icons.person_outline,
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Please enter a username.';
                  if (text.length < 3) {
                    return 'Username must be at least 3 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
            ],
            _AuthTextField(
              controller: _emailController,
              label: 'Email address',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Please enter your email.';
                if (!_isValidEmail(text)) return 'Please enter a valid email.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _AuthTextField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_outline,
              obscureText: !_passwordVisible,
              suffix: IconButton(
                onPressed: () =>
                    setState(() => _passwordVisible = !_passwordVisible),
                icon: Icon(
                  _passwordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
              validator: (value) {
                final text = value ?? '';
                if (text.isEmpty) return 'Please enter your password.';
                if (isSignUp && text.length < 8) {
                  return 'Password must be at least 8 characters.';
                }
                if (!isSignUp && text.length < 6) {
                  return 'Password must be at least 6 characters.';
                }
                return null;
              },
            ),
            if (!isSignUp)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: isBusy ? null : _showForgotPasswordDialog,
                  child: const Text('Forgot password?'),
                ),
              ),
            const SizedBox(height: 26),
            _PrimaryAuthButton(
              label: isSignUp ? 'Create account' : 'Sign in',
              loading: isBusy,
              onPressed: isBusy ? null : _submitEmail,
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: isBusy
                  ? null
                  : () => setState(
                      () => _mode = isSignUp
                          ? _AuthMode.signIn
                          : _AuthMode.signUp,
                    ),
              child: Text.rich(
                TextSpan(
                  text: isSignUp
                      ? 'Already have an account? '
                      : 'Need an account? ',
                  style: const TextStyle(color: Colors.black54),
                  children: [
                    TextSpan(
                      text: isSignUp ? 'Sign in' : 'Create one',
                      style: const TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
  }
}

class _FeatureIcon extends StatelessWidget {
  final IconData icon;

  const _FeatureIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: const Color(0xFFEFFAF4),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, color: _LoginScreenState._green, size: 32),
    );
  }
}

class _SocialAuthButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final String? iconText;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final bool enabled;
  final VoidCallback onPressed;

  const _SocialAuthButton({
    required this.label,
    this.icon,
    this.iconText,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          side: BorderSide(color: borderColor ?? backgroundColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null)
              Icon(icon, size: 24)
            else
              Text(
                iconText ?? '',
                style: TextStyle(
                  color: foregroundColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: foregroundColor,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryAuthButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const _PrimaryAuthButton({
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _LoginScreenState._green,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.4,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.arrow_forward_rounded),
                ],
              ),
      ),
    );
  }
}

class _AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? suffix;
  final String? Function(String?) validator;

  const _AuthTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.suffix,
    required this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _LoginScreenState._green),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _LoginScreenState._green),
        ),
      ),
    );
  }
}
