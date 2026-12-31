import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:calm_campus/screens/calm_bot_sheet.dart';
import 'package:calm_campus/services/calm_bot_service.dart';
import 'package:calm_campus/services/student_dashboard_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('parseSecureEndpoint enforces HTTPS for remote backend APIs', () {
    expect(CalmBotService.parseSecureEndpoint('http://api.example.com/chat'), isNull);
    expect(CalmBotService.parseSecureEndpoint('https://api.example.com/chat'), isNotNull);
    expect(CalmBotService.parseSecureEndpoint(''), isNull);
  });

  test('CalmBotService calls secure backend API with safety constraints', () async {
    CalmBotRequest? capturedRequest;
    final service = CalmBotService(
      apiUrl: 'https://api.calmcampus.edu/v1/calmbot',
      transport: (endpoint, request, bearerToken) async {
        capturedRequest = request;
        expect(endpoint.scheme, 'https');
        return const CalmBotResponse(
          reply: 'Try a 5-minute walk outside to reset between classes.',
          fromBackend: true,
        );
      },
    );

    final response = await service.sendMessage(
      message: 'Any ideas for a study break?',
      latestMood: 'Okay',
    );

    expect(response.fromBackend, isTrue);
    expect(response.isUrgent, isFalse);
    expect(response.reply, contains('5-minute walk'));
    expect(capturedRequest?.toJson()['constraints'], {
      'avoidDiagnoses': true,
      'provideUrgentSupportGuidance': true,
    });
  });

  test('CalmBotService avoids diagnoses and provides urgent-support guidance', () async {
    var backendCalled = false;
    final service = CalmBotService(
      apiUrl: 'https://api.calmcampus.edu/v1/calmbot',
      transport: (endpoint, request, bearerToken) async {
        backendCalled = true;
        return const CalmBotResponse(reply: 'unused');
      },
    );

    final diagnosisResponse = await service.sendMessage(
      message: 'Do I have depression or ADHD? Diagnose me.',
      latestMood: 'Low',
    );
    expect(diagnosisResponse.isUrgent, isFalse);
    expect(diagnosisResponse.reply, contains('cannot diagnose'));
    expect(diagnosisResponse.reply, contains('counsellor'));
    expect(backendCalled, isFalse);

    final urgentResponse = await service.sendMessage(
      message: 'I feel unsafe and want to hurt myself',
    );
    expect(urgentResponse.isUrgent, isTrue);
    expect(urgentResponse.reply, contains('988'));
    expect(urgentResponse.reply, contains('741741'));
    expect(backendCalled, isFalse);
  });

  testWidgets('CalmBotSheet displays urgent-support banner on crisis message', (tester) async {
    final dashboardService = StudentDashboardService();
    final botService = CalmBotService(dashboardService: dashboardService);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalmBotSheet(
            service: dashboardService,
            calmBotService: botService,
            latestMood: 'Stressed',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'I am in crisis and not safe');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Urgent support: Call/text 988'), findsOneWidget);
  });
}
