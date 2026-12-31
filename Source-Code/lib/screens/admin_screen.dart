import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../models/counselling_request.dart';
import '../models/wellness_article.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/wellness_article_service.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';
import 'profile_settings_screen.dart';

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
  final WellnessArticleService _articleService = WellnessArticleService();
  bool _loading = true;
  String? _error;
  List<UserProfile> _pending = [];
  List<CounsellingRequest> _requests = [];
  List<WellnessArticle> _articles = [];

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
      final requests = await _firestore.fetchCounsellingRequests();
      final articles = await _articleService.loadArticles();
      if (!mounted) return;
      setState(() {
        _pending = items;
        _requests = requests;
        _articles = articles;
      });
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

  Future<void> _markRequestReviewed(CounsellingRequest request) async {
    if (!_firestore.isAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase not configured. Updating requests requires Firestore access.')),
      );
      return;
    }
    try {
      await _firestore.updateCounsellingRequestStatus(id: request.id, status: 'reviewed');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _openArticleEditor([WellnessArticle? existing]) async {
    final result = await showDialog<WellnessArticle>(
      context: context,
      builder: (_) => _ArticleEditorDialog(existing: existing),
    );
    if (result != null) {
      await _articleService.saveArticle(result);
      await _load();
    }
  }

  Future<void> _deleteArticle(WellnessArticle article) async {
    await _articleService.deleteArticle(article.id);
    await _load();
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
                IconButton(
                  tooltip: 'Profile & settings',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProfileSettingsScreen(roleLabel: 'Administrator'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings_outlined),
                ),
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
            Row(
              children: [
                Expanded(
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pending counsellors', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Text('${_pending.length}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pending requests', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Text(
                          '${_requests.where((r) => r.isPending).length}',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 24),
            Text('Anonymous counselling requests', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Requests arrive with a pseudonymous ID only, so counsellors can follow up without collecting personal details.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            if (_requests.isEmpty)
              const SectionCard(child: Text('No counselling requests yet.'))
            else
              ..._requests.map(
                (request) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${request.topic} · ${request.pseudonym}',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(request.isPending ? 'Pending' : 'Reviewed'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(request.message, style: Theme.of(context).textTheme.bodyMedium),
                        if (request.isPending) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _markRequestReviewed(request),
                            icon: const Icon(Icons.check_circle_outline_rounded),
                            label: const Text('Mark reviewed'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Text('Wellness articles', style: Theme.of(context).textTheme.titleLarge)),
                FilledButton.icon(
                  onPressed: () => _openArticleEditor(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New article'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Create, edit, or remove wellness articles across Stress, Relationships, Anxiety, and Self-care.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            ..._articles.map(
              (article) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              article.title,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Chip(visualDensity: VisualDensity.compact, label: Text(article.category)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(article.summary, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _openArticleEditor(article),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit'),
                          ),
                          const SizedBox(width: 10),
                          TextButton.icon(
                            onPressed: () => _deleteArticle(article),
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            label: const Text('Delete'),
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

class _ArticleEditorDialog extends StatefulWidget {
  const _ArticleEditorDialog({this.existing});

  final WellnessArticle? existing;

  @override
  State<_ArticleEditorDialog> createState() => _ArticleEditorDialogState();
}

class _ArticleEditorDialogState extends State<_ArticleEditorDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _summaryController;
  late final TextEditingController _contentController;
  late final TextEditingController _readTimeController;
  late String _category;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.existing?.title ?? '');
    _summaryController = TextEditingController(text: widget.existing?.summary ?? '');
    _contentController = TextEditingController(text: widget.existing?.content ?? '');
    _readTimeController = TextEditingController(text: widget.existing?.readTime ?? '3 min read');
    _category = widget.existing?.category ?? WellnessArticle.categories.first;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _contentController.dispose();
    _readTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New wellness article' : 'Edit wellness article'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in WellnessArticle.categories)
                  ChoiceChip(
                    label: Text(item),
                    selected: _category == item,
                    onSelected: (_) => setState(() => _category = item),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _readTimeController,
              decoration: const InputDecoration(labelText: 'Read time'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _summaryController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Summary'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contentController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Article content'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final title = _titleController.text.trim();
            if (title.isEmpty) return;
            Navigator.of(context).pop(
              WellnessArticle(
                id: widget.existing?.id ?? '',
                title: title,
                category: _category,
                summary: _summaryController.text.trim(),
                content: _contentController.text.trim(),
                readTime: _readTimeController.text.trim().isEmpty
                    ? '3 min read'
                    : _readTimeController.text.trim(),
                updatedAt: DateTime.now(),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
