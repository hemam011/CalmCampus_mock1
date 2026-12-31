import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/validation_utils.dart';
import '../widgets/common_widgets.dart';

enum AuthMode { studentLogin, counsellorLogin, register, resetPassword }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.mode,
    required this.onAuthenticated,
  });

  final AuthMode mode;
  final Future<void> Function(String role) onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  bool _loading = false;
  String _registerRole = 'student';
  bool _obscurePassword = true;

  bool get _isRegister => widget.mode == AuthMode.register;
  bool get _isCounsellor => widget.mode == AuthMode.counsellorLogin;
  bool get _isReset => widget.mode == AuthMode.resetPassword;

  String get _title {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return 'Student login';
      case AuthMode.counsellorLogin:
        return 'Counsellor login';
      case AuthMode.register:
        return 'Create account';
      case AuthMode.resetPassword:
        return 'Reset password';
    }
  }

  String get _subtitle {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return 'Sign in to access your check-ins and wellness resources.';
      case AuthMode.counsellorLogin:
        return 'Sign in to access the counsellor workspace.';
      case AuthMode.register:
        return 'Create a student account to save your CalmCampus journey.';
      case AuthMode.resetPassword:
        return 'Enter your email and we will send a password reset link.';
    }
  }

  String get _roleForMode {
    if (_isRegister) return _registerRole;
    return _isCounsellor ? 'counsellor' : 'student';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (_isReset) {
        await _sendReset();
        return;
      }

      if (!_authService.isAvailable) {
        await widget.onAuthenticated(_roleForMode);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Firebase not configured. Continuing in local demo mode.')),
        );
        _goToRole(_roleForMode);
        return;
      }

      if (_isRegister) {
        final cred = await _authService.registerWithEmail(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
        final user = cred?.user;
        if (user != null) {
          await _firestoreService.createOrUpdateProfile(
            UserProfile(
              uid: user.uid,
              name: _nameController.text.trim(),
              email: _emailController.text.trim(),
              role: _roleForMode,
              createdAt: DateTime.now(),
            ),
          );
        }
      } else {
        final cred = await _authService.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
        final user = cred?.user;
        if (user != null) {
          final profile = await _firestoreService.fetchProfile(user.uid);
          if (profile != null) {
            await widget.onAuthenticated(profile.role);
            if (!mounted) return;
            _goToRole(profile.role);
            return;
          }
          await _firestoreService.createOrUpdateProfile(
            UserProfile(
              uid: user.uid,
              name: user.displayName ?? 'Student',
              email: user.email ?? _emailController.text.trim(),
              role: _roleForMode,
              createdAt: DateTime.now(),
            ),
          );
        }
      }
      await widget.onAuthenticated(_roleForMode);
      if (!mounted) return;
      _goToRole(_roleForMode);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ValidationUtils.authError(e))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendReset() async {
    if (!_authService.isAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase is not configured yet. Add Firebase config to enable password recovery.')),
      );
      return;
    }
    await _authService.sendPasswordResetEmail(email: _emailController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password reset email sent. Check your inbox.')),
    );
    context.go(widget.mode == AuthMode.counsellorLogin ? AppRoutes.counsellorLogin : AppRoutes.studentLogin);
  }

  void _goToRole(String role) {
    switch (role) {
      case 'counsellor':
        context.go(AppRoutes.counsellor);
        break;
      case 'admin':
        context.go(AppRoutes.admin);
        break;
      case 'anonymous':
        context.go(AppRoutes.anonymous);
        break;
      case 'student':
      default:
        context.go(AppRoutes.studentHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.onboarding),
        ),
        title: Text(_title),
      ),
      body: ScreenContainer(
        child: ListView(
          children: [
            Text(_title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(_subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 20),
            SectionCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isRegister) ...[
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Full name'),
                        validator: ValidationUtils.name,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: ValidationUtils.email,
                    ),
                    if (!_isReset) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            icon: Icon(_obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                          ),
                        ),
                        validator: _isRegister ? ValidationUtils.password : ValidationUtils.signInPassword,
                      ),
                    ],
                    if (_isRegister) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscurePassword,
                        decoration: const InputDecoration(labelText: 'Confirm password'),
                        validator: (value) =>
                            value != _passwordController.text ? 'Passwords do not match' : null,
                      ),
                      const SizedBox(height: 16),
                      Text('Account type', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Student'),
                            selected: _registerRole == 'student',
                            onSelected: (_) => setState(() => _registerRole = 'student'),
                          ),
                          ChoiceChip(
                            label: const Text('Counsellor'),
                            selected: _registerRole == 'counsellor',
                            onSelected: (_) => setState(() => _registerRole = 'counsellor'),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: Text(_loading
                            ? 'Please wait...'
                            : (_isReset ? 'Send reset link' : (_isRegister ? 'Create account' : 'Sign in'))),
                      ),
                    ),
                    if (_isRegister || (!_isReset && !_isCounsellor)) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => context.go(AppRoutes.resetPassword),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                    ],
                    if (!_authService.isAvailable) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Firebase is not configured yet. You can still continue in local demo mode.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (!_isRegister && !_isReset)
              TextButton(
                onPressed: () => context.go(AppRoutes.register),
                child: const Text('Need an account? Register'),
              )
            else if (_isRegister)
              TextButton(
                onPressed: () => context.go(AppRoutes.studentLogin),
                child: const Text('Already have an account? Student login'),
              ),
          ],
        ),
      ),
    );
  }
}
