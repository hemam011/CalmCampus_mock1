import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({
    super.key,
    required this.onSwitchRole,
  });

  final Future<void> Function() onSwitchRole;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final FirestoreService _firestore = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  String? _error;
  List<UserProfile> _pending = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _firestore.fetchPendingCounsellors();
      if (!mounted) return;
      setState(() => _pending = items);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load pending counsellor requests: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(UserProfile profile, String status) async {
    if (!_firestore.isAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase not configured. Approval requires Firestore access.')),
      );
      return;
    }
    try {
      await _firestore.updateCounsellorStatus(uid: profile.uid, status: status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'active' ? '${profile.name} approved.' : '${profile.name} rejected.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _signOut() async {
    await _auth.signOut();
    await widget.onSwitchRole();
    if (mounted) context.go(AppRoutes.adminLogin);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            Row(
              children: [
                const Expanded(child: CalmCampusHeader(subtitle: 'Administrator workspace')),
                TextButton.icon(
                  onPressed: () async {
                    await widget.onSwitchRole();
                    if (context.mounted) context.go(AppRoutes.roleSelection);
                  },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Switch role'),
                ),
                IconButton(tooltip: 'Sign out', onPressed: _signOut, icon: const Icon(Icons.logout_rounded)),
              ],
            ),
            const SizedBox(height: 20),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.peach.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Counsellor approvals', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Review counsellor registration requests. Only approved counsellors can sign in to the counsellor workspace.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              SectionCard(child: Text(_error!, style: TextStyle(color: colors.error)))
            else if (_pending.isEmpty)
              const SectionCard(child: Text('No pending counsellor requests.'))
            else
              ..._pending.map(
                (profile) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(profile.email, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            FilledButton.icon(
                              onPressed: () => _decide(profile, 'active'),
                              icon: const Icon(Icons.check_rounded),
                              label: const Text('Approve'),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: () => _decide(profile, 'rejected'),
                              icon: const Icon(Icons.close_rounded),
                              label: const Text('Reject'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
