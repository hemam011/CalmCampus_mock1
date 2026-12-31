import '../models/appointment.dart';

/// Validates authorized HTTPS meeting links and enforces participant-only access
/// for online counselling sessions.
class OnlineSessionService {
  const OnlineSessionService._();

  static const Set<String> _allowedExactHosts = {
    'meet.google.com',
    'zoom.us',
    'teams.microsoft.com',
    'meet.calmcampus.edu',
  };

  static const List<String> _allowedSuffixes = [
    '.zoom.us',
    '.teams.microsoft.com',
  ];

  /// Returns `true` only for HTTPS URLs on approved conferencing domains
  /// with no embedded user credentials.
  static bool isAuthorizedMeetingLink(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    if (uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    if (_allowedExactHosts.contains(host)) return true;
    return _allowedSuffixes.any((suffix) => host.endsWith(suffix));
  }

  /// Generates a default authorized CalmCampus meeting room link for an appointment.
  static String createAuthorizedLink(String appointmentId) {
    final safeId = appointmentId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    return 'https://meet.calmcampus.edu/session/$safeId';
  }

  /// Enforces participant-only access: only the assigned student or counsellor
  /// can access the meeting link for an active online session.
  static bool canAccessMeetingLink({
    required CampusAppointment appointment,
    required String userId,
  }) {
    if (!appointment.isOnline || !appointment.isUpcoming) return false;
    if (userId.isEmpty) return false;
    if (appointment.studentId == userId || appointment.counsellorId == userId) {
      return true;
    }
    return appointment.participantIds.contains(userId);
  }
}
