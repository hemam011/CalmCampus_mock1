import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/validation_utils.dart';
import '../widgets/common_widgets.dart';

enum AuthMode {
  studentLogin,
  studentRegister,
  counsellorLogin,
  counsellorRegister,
  adminLogin,
  resetPassword,
}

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
  bool _obscurePassword = true;

  bool get _isRegister => widget.mode == AuthMode.studentRegister || widget.mode == AuthMode.counsellorRegister;
  bool get _isCounsellor => widget.mode == AuthMode.counsellorLogin || widget.mode == AuthMode.counsellorRegister;
  bool get _isAdmin => widget.mode == AuthMode.adminLogin;
  bool get _isReset => widget.mode == AuthMode.resetPassword;

  String get _role {
    if (_isAdmin) return 'admin';
    if (_isCounsellor) return 'counsellor';
    return 'student';
  }

  String get _title {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return 'Student login';
      case AuthMode.studentRegister:
        return 'Student registration';
      case AuthMode.counsellorLogin:
        return 'Counsellor login';
      case AuthMode.counsellorRegister:
        return 'Counsellor registration';
      case AuthMode.adminLogin:
        return 'Admin login';
      case AuthMode.resetPassword:
        return 'Reset password';
    }
  }

  String get _subtitle {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return 'Sign in to access your check-ins and wellness resources.';
      case AuthMode.studentRegister:
        return 'Create a student account to save your CalmCampus journey.';
      case AuthMode.counsellorLogin:
        return 'Counsellor access is separate and requires administrator approval.';
      case AuthMode.counsellorRegister:
        return 'Register as a counsellor. An administrator must approve your account before you can sign in.';
      case AuthMode.adminLogin:
        return 'Administrator sign-in for managing counsellor approvals and program settings.';
      case AuthMode.resetPassword:
        return 'Enter your email and we will send a password reset link.';
    }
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
        await _handleDemoMode();
        return;
      }

      if (_isRegister) {
        await _register();
      } else {
        await _login();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ValidationUtils.authError(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleDemoMode() async {
    if (widget.mode == AuthMode.counsellorRegister) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase not configured. Counsellor approval can be tested after Firebase setup.')),
      );
      context.go(AppRoutes.counsellorPending);
      return;
    }
    await widget.onAuthenticated(_role);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Firebase not configured. Continuing in local demo mode.')),
    );
    _goToRole(_role);
  }

  Future<void> _register() async {
    final cred = await _authService.registerWithEmail(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    final user = cred?.user;
    if (user == null) throw Exception('Registration failed.');

    final status = _isCounsellor ? 'pending' : 'active';
    await _firestoreService.createOrUpdateProfile(
      UserProfile(
        uid: user.uid,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        role: _role,
        status: status,
        createdAt: DateTime.now(),
      ),
    );

    if (_isCounsellor) {
      await _authService.signOut();
      if (!mounted) return;
      context.go(AppRoutes.counsellorPending);
      return;
    }

    await widget.onAuthenticated(_role);
    if (!mounted) return;
    _goToRole(_role);
  }

  Future<void> _login() async {
    final cred = await _authService.signInWithEmail(
      email: _emailController.text,
      password: _passwordController.text,
    );
    final user = cred?.user;
    if (user == null) throw Exception('Sign-in failed.');

    var profile = await _firestoreService.fetchProfile(user.uid);
    profile ??= await _bootstrapProfileFromAuth(
      uid: user.uid,
      name: user.displayName ?? _defaultNameForRole(_role),
      email: user.email ?? _emailController.text.trim(),
      role: _role,
    );

    // Secure role verification: account role must match the portal being used.
    if (profile.role != _role) {
      await _authService.signOut();
      throw Exception(_wrongPortalMessage(profile.role));
    }

    // Counsellor approval gate.
    if (profile.role == 'counsellor') {
      if (profile.isPending) {
        await _authService.signOut();
        if (!mounted) return;
        context.go(AppRoutes.counsellorPending);
        return;
      }
      if (profile.isRejected) {
        await _authService.signOut();
        throw Exception('Counsellor access was not approved. Please contact the administrator.');
      }
    }

    if (!profile.isActive) {
      await _authService.signOut();
      throw Exception('This account is not active. Please contact support.');
    }

    await widget.onAuthenticated(profile.role);
    if (!mounted) return;
    _goToRole(profile.role);
  }

  String _defaultNameForRole(String role) {
    switch (role) {
      case 'admin':
        return 'Administrator';
      case 'counsellor':
        return 'Counsellor';
      default:
        return 'Student';
    }
  }

  String _wrongPortalMessage(String actualRole) {
    switch (actualRole) {
      case 'counsellor':
        return 'This is a counsellor account. Please use counsellor login.';
      case 'admin':
        return 'This is an administrator account. Please use admin login.';
      default:
        return 'This is a student account. Please use student login.';
    }
  }

  Future<UserProfile> _bootstrapProfileFromAuth({
    required String uid,
    required String name,
    required String email,
    required String role,
  }) async {
    // Only bootstrap student/admin as active by default; counsellors remain pending.
    final profile = UserProfile(
      uid: uid,
      name: name,
      email: email,
      role: role,
      status: role == 'counsellor' ? 'pending' : 'active',
      createdAt: DateTime.now(),
    );
    await _firestoreService.createOrUpdateProfile(profile);
    return profile;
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
    context.go(AppRoutes.studentLogin);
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
                        validator: (value) => value != _passwordController.text ? 'Passwords do not match' : null,
                      ),
                    ],
                    if (_isCounsellor && _isRegister) ...[
                      const SizedBox(height: 12),
                      Text(
                        'After registration, your account will be reviewed by an administrator.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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
                    if (!_isReset) ...[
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
                        'Firebase is not configured yet. Local demo mode allows navigation for testing.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ..._footerLinks(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _footerLinks(BuildContext context) {
    switch (widget.mode) {
      case AuthMode.studentLogin:
        return [
          TextButton(onPressed: () => context.go(AppRoutes.studentRegister), child: const Text('New student? Create an account')),
          TextButton(onPressed: () => context.go(AppRoutes.counsellorLogin), child: const Text('Counsellor login')),
        ];
      case AuthMode.studentRegister:
        return [
          TextButton(onPressed: () => context.go(AppRoutes.studentLogin), child: const Text('Already have a student account? Sign in')),
        ];
      case AuthMode.counsellorLogin:
        return [
          TextButton(onPressed: () => context.go(AppRoutes.counsellorRegister), child: const Text('New counsellor? Request access')),
          TextButton(onPressed: () => context.go(AppRoutes.studentLogin), child: const Text('Student login')),
        ];
      case AuthMode.counsellorRegister:
        return [
          TextButton(onPressed: () => context.go(AppRoutes.counsellorLogin), child: const Text('Already registered? Counsellor sign in')),
        ];
      case AuthMode.adminLogin:
        return [
          TextButton(onPressed: () => context.go(AppRoutes.studentLogin), child: const Text('Student login')),
        ];
      case AuthMode.resetPassword:
        return [
          TextButton(onPressed: () => context.go(AppRoutes.studentLogin), child: const Text('Back to student login')),
        ];
    }
  }
}
