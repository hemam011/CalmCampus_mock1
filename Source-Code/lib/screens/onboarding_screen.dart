import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onComplete,
    required this.onAnonymous,
  });

  final Future<void> Function() onComplete;
  final Future<void> Function() onAnonymous;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    (
      icon: Icons.spa_rounded,
      title: 'Welcome to CalmCampus',
      body: 'A supportive space to pause, reflect, and find calm during busy campus days.',
    ),
    (
      icon: Icons.favorite_rounded,
      title: 'Check in with yourself',
      body: 'Track how you feel with quick, private mood check-ins and gentle self-care tools.',
    ),
    (
      icon: Icons.verified_user_rounded,
      title: 'Safe, role-based support',
      body: 'Students and counsellors have separate sign-in. Counsellor access is verified by an administrator.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    if (_index < _pages.length - 1) {
      await _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }
    await widget.onComplete();
    if (mounted) context.go(AppRoutes.studentLogin);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: ScreenContainer(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    await widget.onComplete();
                    if (context.mounted) context.go(AppRoutes.studentLogin);
                  },
                  child: const Text('Skip'),
                ),
              ),
              SizedBox(
                height: 340,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final page = _pages[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(color: colors.primaryContainer, shape: BoxShape.circle),
                            child: Icon(page.icon, size: 56, color: colors.primary),
                          ),
                          const SizedBox(height: 28),
                          Text(page.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: Text(
                              page.body,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? colors.primary : colors.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _goNext,
                      icon: Icon(_index < _pages.length - 1 ? Icons.arrow_forward_rounded : Icons.school_rounded),
                      label: Text(_index < _pages.length - 1 ? 'Next' : 'Student login'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.onComplete();
                        if (context.mounted) context.go(AppRoutes.studentRegister);
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Student registration'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.onComplete();
                        if (context.mounted) context.go(AppRoutes.counsellorLogin);
                      },
                      icon: const Icon(Icons.support_agent_rounded),
                      label: const Text('Counsellor login'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.onComplete();
                        if (context.mounted) context.go(AppRoutes.counsellorRegister);
                      },
                      icon: const Icon(Icons.verified_user_outlined),
                      label: const Text('Counsellor registration (approval required)'),
                    ),
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: () async {
                        await widget.onComplete();
                        await widget.onAnonymous();
                        if (context.mounted) context.go(AppRoutes.anonymous);
                      },
                      icon: const Icon(Icons.visibility_off_rounded),
                      label: const Text('Continue anonymously'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await widget.onComplete();
                        if (context.mounted) context.go(AppRoutes.adminLogin);
                      },
                      child: const Text('Administrator login'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Anonymous mode lets you use calming tools without creating an account.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
