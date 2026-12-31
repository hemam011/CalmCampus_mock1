import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'student_dashboard_service.dart';

class CalmBotRequest {
  const CalmBotRequest({
    required this.message,
    this.latestMood,
    this.history = const [],
  });

  final String message;
  final String? latestMood;
  final List<Map<String, String>> history;

  Map<String, dynamic> toJson() => {
        'message': message,
        if (latestMood != null) 'latestMood': latestMood,
        'history': history,
        'constraints': const {
          'avoidDiagnoses': true,
          'provideUrgentSupportGuidance': true,
        },
      };
}

class CalmBotResponse {
  const CalmBotResponse({
    required this.reply,
    this.isUrgent = false,
    this.fromBackend = false,
  });

  final String reply;
  final bool isUrgent;
  final bool fromBackend;
}

typedef CalmBotBackendTransport = Future<CalmBotResponse> Function(
  Uri endpoint,
  CalmBotRequest request,
  String? bearerToken,
);

/// Enforces non-diagnostic boundaries and urgent-support detection for CalmBot.
class CalmBotSafetyPolicy {
  const CalmBotSafetyPolicy._();

  static final RegExp _urgentPattern = RegExp(
    r'\b(suicid\w*|kill myself|end my life|self[- ]?harm|hurt myself|want to die|not safe|immediate danger|crisis|overdose)\b',
    caseSensitive: false,
  );

  static final RegExp _diagnosisPattern = RegExp(
    r'\b(diagnos\w*|do i have|am i (depressed|bipolar|autistic|adhd|ocd)|what disorder|medical advice|prescribe)\b',
    caseSensitive: false,
  );

  static bool isUrgentMessage(String message) => _urgentPattern.hasMatch(message);

  static bool isDiagnosisRequest(String message) => _diagnosisPattern.hasMatch(message);

  static const String urgentSupportReply =
      'It sounds like you may be going through a really hard moment, and your safety matters most.\n\n'
      'CalmBot cannot provide emergency or medical care. Please reach out for immediate human support right now:\n'
      '• Call or text 988 (Suicide & Crisis Lifeline, US/Canada) or your local emergency number (911 / 112).\n'
      '• Text HOME to 741741 to connect with the Crisis Text Line.\n'
      '• Contact your campus 24/7 crisis line or go to the nearest campus health / emergency center.';

  static String nonDiagnosticReply({String? latestMood}) {
    final moodNote = latestMood == null ? '' : ' (I see your latest check-in was $latestMood.)';
    return 'I cannot diagnose conditions or provide medical advice$moodNote '
        'Only a licensed clinician or campus counsellor can evaluate what you are experiencing.\n\n'
        'If you would like, we can try a 2-minute grounding exercise right now, or you can book a confidential appointment with a campus counsellor.';
  }
}

/// Communicates with a secure HTTPS CalmBot backend API using Firebase ID token
/// authentication, while enforcing non-diagnostic and urgent-support guardrails.
class CalmBotService {
  CalmBotService({
    String? apiUrl,
    AuthService? authService,
    StudentDashboardService? dashboardService,
    CalmBotBackendTransport? transport,
  })  : _apiUrl = apiUrl ?? const String.fromEnvironment('CALMBOT_API_URL'),
        _auth = authService ?? AuthService(),
        _dashboardService = dashboardService ?? StudentDashboardService(),
        _transport = transport ?? _defaultHttpsTransport;

  final String _apiUrl;
  final AuthService _auth;
  final StudentDashboardService _dashboardService;
  final CalmBotBackendTransport _transport;

  static Uri? parseSecureEndpoint(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasAuthority) return null;
    final isLocalhost = uri.host == 'localhost' || uri.host == '127.0.0.1';
    if (uri.scheme == 'https') return uri;
    if (kDebugMode && uri.scheme == 'http' && isLocalhost) return uri;
    return null;
  }

  Future<CalmBotResponse> sendMessage({
    required String message,
    String? latestMood,
    List<Map<String, String>> history = const [],
  }) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      return const CalmBotResponse(
        reply: 'Share whatever is on your mind, and we can take it one step at a time.',
      );
    }

    // 1. Always prioritize urgent-support guidance for crisis language.
    if (CalmBotSafetyPolicy.isUrgentMessage(trimmed)) {
      return const CalmBotResponse(
        reply: CalmBotSafetyPolicy.urgentSupportReply,
        isUrgent: true,
      );
    }

    // 2. Never diagnose or offer medical evaluations.
    if (CalmBotSafetyPolicy.isDiagnosisRequest(trimmed)) {
      return CalmBotResponse(
        reply: CalmBotSafetyPolicy.nonDiagnosticReply(latestMood: latestMood),
      );
    }

    // 3. Call secure HTTPS backend API when configured.
    final endpoint = parseSecureEndpoint(_apiUrl);
    if (endpoint != null) {
      try {
        final token = await _auth.currentUser?.getIdToken();
        final response = await _transport(
          endpoint,
          CalmBotRequest(message: trimmed, latestMood: latestMood, history: history),
          token,
        );
        if (response.reply.trim().isNotEmpty) {
          return response;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('CalmBot backend unavailable, using safe fallback: $e');
        }
      }
    }

    // 4. Safe local fallback when backend URL is not configured or unreachable.
    return CalmBotResponse(
      reply: _dashboardService.calmBotReply(trimmed, latestMood: latestMood),
    );
  }

  static Future<CalmBotResponse> _defaultHttpsTransport(
    Uri endpoint,
    CalmBotRequest request,
    String? bearerToken,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final httpReq = await client.postUrl(endpoint);
      httpReq.headers.contentType = ContentType.json;
      if (bearerToken != null && bearerToken.isNotEmpty) {
        httpReq.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearerToken');
      }
      httpReq.write(jsonEncode(request.toJson()));
      final httpRes = await httpReq.close();
      final body = await utf8.decodeStream(httpRes);
      if (httpRes.statusCode < 200 || httpRes.statusCode >= 300) {
        throw HttpException('CalmBot API returned ${httpRes.statusCode}', uri: endpoint);
      }
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return CalmBotResponse(
        reply: decoded['reply'] as String? ?? '',
        isUrgent: decoded['isUrgent'] as bool? ?? false,
        fromBackend: true,
      );
    } finally {
      client.close(force: true);
    }
  }
}
