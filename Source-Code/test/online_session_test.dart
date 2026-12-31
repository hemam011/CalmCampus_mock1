import 'package:flutter_test/flutter_test.dart';

import 'package:calm_campus/models/appointment.dart';
import 'package:calm_campus/services/online_session_service.dart';

void main() {
  test('isAuthorizedMeetingLink allows only approved HTTPS conferencing hosts', () {
    expect(OnlineSessionService.isAuthorizedMeetingLink('https://meet.google.com/abc-defg-hij'), isTrue);
    expect(OnlineSessionService.isAuthorizedMeetingLink('https://us02web.zoom.us/j/123456'), isTrue);
    expect(OnlineSessionService.isAuthorizedMeetingLink('https://teams.microsoft.com/l/meetup-join/1'), isTrue);
    expect(OnlineSessionService.isAuthorizedMeetingLink('https://meet.calmcampus.edu/session/apt1'), isTrue);

    expect(OnlineSessionService.isAuthorizedMeetingLink('http://meet.google.com/abc-defg-hij'), isFalse);
    expect(OnlineSessionService.isAuthorizedMeetingLink('https://evil.example.com/meet'), isFalse);
    expect(OnlineSessionService.isAuthorizedMeetingLink('https://user:pass@meet.google.com/abc'), isFalse);
    expect(OnlineSessionService.isAuthorizedMeetingLink(''), isFalse);
  });

  test('canAccessMeetingLink enforces participant-only access for active online sessions', () {
    final onlineApt = CampusAppointment(
      id: 'apt-1',
      studentId: 'student-1',
      counsellorId: 'counsellor-1',
      topic: 'Anxiety',
      slotLabel: '10:00 AM',
      mode: 'Online',
      status: 'confirmed',
      meetingLink: OnlineSessionService.createAuthorizedLink('apt-1'),
      createdAt: DateTime(2026, 12, 31),
    );

    expect(OnlineSessionService.canAccessMeetingLink(appointment: onlineApt, userId: 'student-1'), isTrue);
    expect(OnlineSessionService.canAccessMeetingLink(appointment: onlineApt, userId: 'counsellor-1'), isTrue);
    expect(OnlineSessionService.canAccessMeetingLink(appointment: onlineApt, userId: 'other-user'), isFalse);
    expect(OnlineSessionService.canAccessMeetingLink(appointment: onlineApt, userId: 'admin-1'), isFalse);

    final cancelledApt = onlineApt.copyWith(status: 'cancelled');
    expect(OnlineSessionService.canAccessMeetingLink(appointment: cancelledApt, userId: 'student-1'), isFalse);

    final offlineApt = onlineApt.copyWith(mode: 'Offline');
    expect(OnlineSessionService.canAccessMeetingLink(appointment: offlineApt, userId: 'student-1'), isFalse);
  });

  test('CampusAppointment serializes meetingLink and participantIds', () {
    final apt = CampusAppointment(
      id: 'apt-9',
      studentId: 'student-9',
      counsellorId: 'counsellor-9',
      topic: 'Stress',
      slotLabel: '2:30 PM',
      mode: 'Online',
      meetingLink: 'https://meet.calmcampus.edu/session/apt-9',
      createdAt: DateTime(2026, 12, 31),
    );
    final restored = CampusAppointment.fromJson(apt.toJson());
    expect(restored.meetingLink, 'https://meet.calmcampus.edu/session/apt-9');
    expect(restored.participantIds, containsAll(['student-9', 'counsellor-9']));
  });
}
