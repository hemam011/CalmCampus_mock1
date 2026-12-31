import 'package:material_ui/material_ui.dart';

import '../services/calm_bot_service.dart';
import '../services/student_dashboard_service.dart';

class CalmBotMessage {
  const CalmBotMessage({
    required this.text,
    required this.isUser,
    this.isUrgent = false,
  });

  final String text;
  final bool isUser;
  final bool isUrgent;
}

class CalmBotSheet extends StatefulWidget {
  const CalmBotSheet({
    super.key,
    required this.service,
    this.calmBotService,
    this.latestMood,
  });

  final StudentDashboardService service;
  final CalmBotService? calmBotService;
  final String? latestMood;

  @override
  State<CalmBotSheet> createState() => _CalmBotSheetState();
}

class _CalmBotSheetState extends State<CalmBotSheet> {
  final _controller = TextEditingController();
  late final CalmBotService _botService;
  late final List<CalmBotMessage> _messages;
  bool _sending = false;
  bool _showUrgentBanner = false;

  static const _quickPrompts = [
    'Help me breathe',
    'Book a counsellor',
    'Suggest campus events',
    'Study break ideas',
  ];

  @override
  void initState() {
    super.initState();
    _botService = widget.calmBotService ?? CalmBotService(dashboardService: widget.service);
    final moodGreeting = widget.latestMood == null
        ? 'Hi! I am CalmBot. How can I support your campus day?'
        : 'Hi! I am CalmBot. I noticed your latest check-in was ${widget.latestMood}. How can I support you right now?';
    _messages = [CalmBotMessage(text: moodGreeting, isUser: false)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _sending) return;

    final history = _messages
        .map((m) => {'role': m.isUser ? 'user' : 'assistant', 'content': m.text})
        .toList();

    setState(() {
      _messages.add(CalmBotMessage(text: text, isUser: true));
      _sending = true;
    });
    _controller.clear();

    final response = await _botService.sendMessage(
      message: text,
      latestMood: widget.latestMood,
      history: history,
    );

    if (!mounted) return;
    setState(() {
      _sending = false;
      if (response.isUrgent) _showUrgentBanner = true;
      _messages.add(
        CalmBotMessage(
          text: response.reply,
          isUser: false,
          isUrgent: response.isUrgent,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
      child: SizedBox(
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(Icons.smart_toy_outlined, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CalmBot', style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        'Supportive wellness companion · No diagnoses · Not for emergencies',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close CalmBot',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (_showUrgentBanner) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.emergency_outlined, color: colors.onErrorContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Urgent support: Call/text 988, text HOME to 741741, or contact campus/local emergency services (911 / 112).',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onErrorContainer,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final prompt in _quickPrompts)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(prompt),
                        onPressed: _sending ? null : () => _send(prompt),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: _messages.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final bubbleColor = msg.isUser
                      ? colors.primary
                      : msg.isUrgent
                          ? colors.errorContainer
                          : colors.surfaceContainerHighest;
                  final textColor = msg.isUser
                      ? colors.onPrimary
                      : msg.isUrgent
                          ? colors.onErrorContainer
                          : colors.onSurface;

                  return Align(
                    alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 320),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        msg.text,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: textColor),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_sending)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                      hintText: 'Ask CalmBot for breathing, events, or support...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Send message',
                  onPressed: _sending ? null : () => _send(_controller.text),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
