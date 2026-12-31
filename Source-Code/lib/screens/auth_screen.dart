import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../widgets/common_widgets.dart';

enum AuthMode { studentLogin, counsellorLogin, register }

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
  final AuthService _authService = AuthService();

  bool _loading = false;
  String _registerRole = 'student';

  bool get _isRegister => widget.mode == AuthMode.register;
  bool get _isCounsellor => widget.mode == AuthMode.counsellorLogin;

  String get _title {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return 'Student login';
      case AuthMode.counsellorLogin:
        return 'Counsellor login';
      case AuthMode.register:
        return 'Create account';
    }
  }

  String get _subtitle {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return 'Sign in to access your check-ins and wellness resources.';
      case AuthMode.counsellorLogin:
        return 'Sign in to access the counsellor workspace.';
      case AuthMode.register:
        return 'Create an account to save your CalmCampus journey.';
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
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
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
        await _authService.registerWithEmail(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await _authService.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      await widget.onAuthenticated(_roleForMode);
      if (!mounted) return;
      _goToRole(_roleForMode);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not continue: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) {
                        final value = v?.trim() ?? '';
                        if (value.isEmpty) return 'Enter your email';
                        if (!value.contains('@')) return 'Enter a valid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password'),
                      validator: (v) {
                        final value = v ?? '';
                        if (value.isEmpty) return 'Enter your password';
                        if (value.length < 6) return 'Password must be at least 6 characters';
                        return null;
                      },
                    ),
                    if (_isRegister) ...[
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
                        child: Text(_loading ? 'Please wait...' : (_isRegister ? 'Create account' : 'Sign in')),
                      ),
                    ),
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
            if (!_isRegister)
              TextButton(
                onPressed: () => context.go(AppRoutes.register),
                child: const Text('Need an account? Register'),
              )
            else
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
