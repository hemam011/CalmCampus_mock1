class AppConstants {
  static const appName = 'CalmCampus';
  static const tagline = 'Your campus wellness companion';
  static const moodStorageKey = 'calm_campus_mood_entries';
  static const anonymousMoodStorageKey = 'calm_campus_anonymous_mood_entries';
  static const anonymousRequestsStorageKey = 'calm_campus_anonymous_requests';
  static const anonymousIdentityKey = 'calm_campus_anonymous_identity';

  static const moodOptions = <String, String>{
    'Great': '😄',
    'Good': '🙂',
    'Okay': '😐',
    'Low': '😔',
    'Stressed': '😣',
  };

  static const supportActivities = [
    'Study break',
    'Exercise',
    'Talked to a friend',
    'Meditation',
    'Good sleep',
    'Hydrated',
  ];
}
