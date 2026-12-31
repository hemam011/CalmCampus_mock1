import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../models/anonymous_identity.dart';
import '../models/counselling_request.dart';
import '../providers/app_state.dart';
import '../routes/app_routes.dart';
import '../screens/calculator_screen.dart';
import '../screens/history_screen.dart';
import '../services/anonymous_mood_repository.dart';
import '../services/anonymous_session_service.dart';
import '../utils/date_format.dart';
import '../utils/validation_utils.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_theme.dart';

const _requestTopics = [
  'Academic stress',
  'Anxiety or worry',
  'Sleep',
  'Relationships',
  'General support',
];

class AnonymousScreen extends StatefulWidget {
  const AnonymousScreen({
    super.key,
    required this.onSwitchRole,
    this.sessionService,
  });

  final Future<void> Function() onSwitchRole;
  final AnonymousSessionService? sessionService;

  @override
  State<AnonymousScreen> createState() => _AnonymousScreenState();
}

class _AnonymousScreenState extends State<AnonymousScreen> {
  late final AnonymousSessionService _sessionService;
  late final AppState _appState;
  AnonymousIdentity? _identity;
  List<CounsellingRequest> _requests = [];
  int _index = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sessionService = widget.sessionService ?? AnonymousSessionService();
    _appState = AppState(repository: AnonymousMoodRepository(_sessionService));
    _bootstrap();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      await _appState.load();
      final identity = await _sessionService.ensureAnonymousSession();
      final requests = await _sessionService.loadRequests(identity);
      if (!mounted) return;
      setState(() {
        _identity = identity;
        _requests = requests;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not start anonymous session: $e';
        _loading = false;
      });
    }
  }

  Future<void> _submitRequest(String topic, String message) async {
    final identity = _identity;
    if (identity == null) return;
    await _sessionService.submitRequest(identity: identity, topic: topic, message: message);
    final requests = await _sessionService.loadRequests(identity);
    if (!mounted) return;
    setState(() => _requests = requests);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Counselling request sent using your pseudonymous ID.')),
    );
  }

  Future<void> _leaveAnonymousMode() async {
    await _sessionService.endAnonymousSession();
    await widget.onSwitchRole();
    if (mounted) context.go(AppRoutes.roleSelection);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final identity = _identity;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anonymous space'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await widget.onSwitchRole();
              if (context.mounted) context.go(AppRoutes.roleSelection);
            },
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Switch role'),
          ),
          IconButton(
            tooltip: 'Leave anonymous mode and clear local data',
            onPressed: _leaveAnonymousMode,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || identity == null
              ? ScreenContainer(
                  child: SectionCard(child: Text(_error ?? 'Unable to start anonymous session.')),
                )
              : AppStateScope(
                  notifier: _appState,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        color: colors.surfaceContainerLowest,
                        child: ScreenContainer(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          child: Row(
                            children: [
                              Icon(Icons.visibility_off_rounded, size: 18, color: colors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pseudonymous ID: ${identity.pseudonym}',
                                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    Text(
                                      '${_appState.entries.length} check-ins · ${_requests.length} requests',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy pseudonymous ID',
                                onPressed: () async {
                                  await Clipboard.setData(ClipboardData(text: identity.pseudonym));
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Copied ${identity.pseudonym}')),
                                  );
                                },
                                icon: const Icon(Icons.copy_all_outlined, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: IndexedStack(
                          index: _index,
                          children: [
                            CalculatorScreen(),
                            const HistoryScreen(),
                            const _AnonymousResourcesTab(),
                            _CounsellingRequestsTab(
                              identity: identity,
                              requests: _requests,
                              onSubmit: _submitRequest,
                            ),
                          ],
                        ),
                      ),
                      NavigationBar(
                        selectedIndex: _index,
                        onDestinationSelected: (i) => setState(() => _index = i),
                        destinations: const [
                          NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Check-in'),
                          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'History'),
                          NavigationDestination(icon: Icon(Icons.self_improvement_outlined), selectedIcon: Icon(Icons.self_improvement), label: 'Resources'),
                          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Requests'),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _AnonymousResourcesTab extends StatelessWidget {
  const _AnonymousResourcesTab();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(subtitle: 'Gentle tools for anonymous campus days.'),
            const SizedBox(height: 20),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.mint.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Private by design', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Your mood check-ins and requests are linked to a pseudonymous ID only. No name, email, or student number is collected in anonymous mode.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const ResourceTile(
              title: 'Quick breathing',
              description: 'Inhale slowly for 4, hold for 4, exhale for 4. Repeat 4 times.',
              meta: '2 minutes',
              icon: Icons.air_rounded,
              tint: AppColors.lavenderLight,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Grounding check',
              description: 'Name 5 things you can see and 4 things you can feel right now.',
              meta: 'Mindful reset',
              icon: Icons.spa_outlined,
              tint: AppColors.peach,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Study reset',
              description: 'Step away from your screen, stretch, and drink water before your next task.',
              meta: '5 minutes',
              icon: Icons.local_cafe_outlined,
              tint: AppColors.blush,
            ),
            const SizedBox(height: 12),
            const ResourceTile(
              title: 'Reach out',
              description: 'Talking with a trusted friend, mentor, or counsellor can lighten the load.',
              meta: 'Connection matters',
              icon: Icons.people_outline_rounded,
              tint: AppColors.mint,
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.volunteer_activism_outlined, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('When you need more help', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          'CalmCampus is not an emergency service. If you feel unsafe or in immediate danger, contact local emergency services or your campus emergency line right away.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounsellingRequestsTab extends StatefulWidget {
  const _CounsellingRequestsTab({
    required this.identity,
    required this.requests,
    required this.onSubmit,
  });

  final AnonymousIdentity identity;
  final List<CounsellingRequest> requests;
  final Future<void> Function(String topic, String message) onSubmit;

  @override
  State<_CounsellingRequestsTab> createState() => _CounsellingRequestsTabState();
}

class _CounsellingRequestsTabState extends State<_CounsellingRequestsTab> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  String _topic = _requestTopics.first;
  bool _submitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(_topic, _messageController.text);
      if (!mounted) return;
      _messageController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send request: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: ListView(
          children: [
            const CalmCampusHeader(subtitle: 'Ask for support without sharing your identity.'),
            const SizedBox(height: 20),
            SectionCard(
              color: Theme.of(context).brightness == Brightness.dark ? null : AppColors.lavenderLight.withValues(alpha: 0.3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Request a counselling check-in', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Requests are tagged with your pseudonymous ID (${widget.identity.pseudonym}). Please avoid including your name, student number, or phone number.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('What would you like support with?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final topic in _requestTopics)
                          ChoiceChip(
                            label: Text(topic),
                            selected: _topic == topic,
                            onSelected: (_) => setState(() => _topic = topic),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _messageController,
                      maxLines: 5,
                      maxLength: 2000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Message',
                        hintText: 'Share what is on your mind and how a counsellor can help...',
                      ),
                      validator: ValidationUtils.counsellingMessage,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _submit,
                        icon: const Icon(Icons.send_rounded),
                        label: Text(_submitting ? 'Sending...' : 'Send counselling request'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Your requests', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            if (widget.requests.isEmpty)
              const SectionCard(
                child: Text('No counselling requests yet. You can send one whenever you are ready.'),
              )
            else
              ...widget.requests.map(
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
                                request.topic,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(request.isPending ? 'Pending review' : 'Reviewed'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${request.pseudonym} · ${formatDateTime(request.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 10),
                        Text(request.message, style: Theme.of(context).textTheme.bodyMedium),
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
