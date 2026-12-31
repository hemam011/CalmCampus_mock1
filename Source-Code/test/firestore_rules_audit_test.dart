import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('firestore.rules enforces role permissions, schema validation and privacy defaults', () {
    final rules = File('firestore.rules').readAsStringSync();

    // Non-anonymous guard blocks anonymous users from student/counsellor/admin records.
    expect(rules, contains('function isNonAnonymous()'));
    expect(rules, contains("request.auth.token.firebase.sign_in_provider != 'anonymous'"));

    // Mood entries validate allowed moods, note length, and owner-only access.
    expect(rules, contains("data.mood in ['Great', 'Good', 'Okay', 'Low', 'Stressed']"));
    expect(rules, contains('data.note.size() <= 2000'));

    // Counselling requests enforce pseudonym format and message bounds.
    expect(rules, contains('request.resource.data.message.size() >= 10'));
    expect(rules, contains('request.resource.data.message.size() <= 2000'));

    // Appointments restrict counsellor access to the assigned counsellor only
    // and validate meetingLink & participantIds.
    expect(rules, contains('isApprovedCounsellor() && resource.data.counsellorId == request.auth.uid'));
    expect(rules, contains("'meetingLink'"));
    expect(rules, contains("'participantIds'"));
    expect(rules, contains("data.mode in ['Online', 'Offline']"));

    // Online session links are participant-only and HTTPS-validated.
    expect(rules, contains('match /online_sessions/{appointmentId}'));
    expect(rules, contains('request.auth.uid in resource.data.participantIds'));
    expect(rules, contains('function isValidMeetingLink(link)'));

    // Default deny for unmatched paths.
    expect(rules, contains('match /{document=**}'));
    expect(rules, contains('allow read, write: if false;'));
  });
}
