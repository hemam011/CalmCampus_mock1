import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/theme_controller.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/common_widgets.dart';
import '../widgets/notification_preferences_sheet.dart';

/// Editable user profile, appearance (Light/Dark/System), and notification
/// settings screen shared across Student, Counsellor, and Admin spaces.
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({
    super.key,
    this.authService,
    this.firestoreService,
    this.roleLabel = 'Member',
  });

  final AuthService? authService;
  final FirestoreService? firestoreService;
  final String roleLabel;

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  static const _localNameKey = 'calm_campus_profile_name';
  static const _localEmailKey = 'calm_campus_profile_email';

  late final AuthService _auth;
  late final FirestoreService _firestore;
  final _nameController = TextEditingController();
  String _email = '';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
    _firestore = widget.firestoreService ?? FirestoreService();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    var name = prefs.getString(_localNameKey) ?? '';
    var email = prefs.getString(_localEmailKey) ?? '';

    final user = _auth.currentUser;
    if (user != null) {
      email = user.email ?? email;
      if (_firestore.isAvailable) {
        final profile = await _firestore.fetchProfile(user.uid);
        if (profile != null) {
          name = profile.name;
          email = profile.email;
        }
      } else if (name.isEmpty) {
        name = user.displayName ?? '';
      }
    }

    if (!mounted) return;
    setState(() {
      _nameController.text = name;
      _email = email;
      _loading = false;
    });
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter at least 2 characters for your name.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localNameKey, name);

      final user = _auth.currentUser;
      if (user != null && _firestore.isAvailable) {
        final existing = await _firestore.fetchProfile(user.uid);
        if (existing != null) {
          await _firestore.createOrUpdateProfile(
            UserProfile(
              uid: existing.uid,
              name: name,
              email: existing.email,
              role: existing.role,
              status: existing.status,
              createdAt: existing.createdAt,
            ),
          );
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final themeController = ThemeControllerScope.maybeOf(context);
    final currentMode = themeController?.mode ?? ThemeMode.system;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ScreenContainer(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                children: [
                  CalmCampusHeader(subtitle: '${widget.roleLabel} account · Manage profile & preferences'),
                  const SizedBox(height: 20),
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('User profile', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Display name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_email.isNotEmpty)
                          Text(
                            'Email: $_email',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _saving ? null : _saveProfile,
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: Text(_saving ? 'Saving...' : 'Save profile'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 6),
                        Text(
                          'Choose light, dark, or match your device theme.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto_outlined)),
                            ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                            ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                          ],
                          selected: {currentMode},
                          onSelectionChanged: (selection) {
                            themeController?.setMode(selection.first);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.notifications_outlined, color: colors.primary),
                      title: const Text('Notification preferences'),
                      subtitle: const Text('Discreet previews, confirmations, cancellations, and reminders'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          builder: (_) => const NotificationPreferencesSheet(),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
