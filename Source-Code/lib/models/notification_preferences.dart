class NotificationPreferences {
  const NotificationPreferences({
    this.confirmationsEnabled = true,
    this.cancellationsEnabled = true,
    this.remindersEnabled = true,
    this.discreetMode = true,
  });

  final bool confirmationsEnabled;
  final bool cancellationsEnabled;
  final bool remindersEnabled;

  /// When enabled, notifications hide counselling topics, counsellor names,
  /// and sensitive details so lock-screen previews stay private.
  final bool discreetMode;

  NotificationPreferences copyWith({
    bool? confirmationsEnabled,
    bool? cancellationsEnabled,
    bool? remindersEnabled,
    bool? discreetMode,
  }) {
    return NotificationPreferences(
      confirmationsEnabled: confirmationsEnabled ?? this.confirmationsEnabled,
      cancellationsEnabled: cancellationsEnabled ?? this.cancellationsEnabled,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      discreetMode: discreetMode ?? this.discreetMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'confirmationsEnabled': confirmationsEnabled,
        'cancellationsEnabled': cancellationsEnabled,
        'remindersEnabled': remindersEnabled,
        'discreetMode': discreetMode,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      confirmationsEnabled: json['confirmationsEnabled'] as bool? ?? true,
      cancellationsEnabled: json['cancellationsEnabled'] as bool? ?? true,
      remindersEnabled: json['remindersEnabled'] as bool? ?? true,
      discreetMode: json['discreetMode'] as bool? ?? true,
    );
  }
}
