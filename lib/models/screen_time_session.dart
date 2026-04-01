class ScreenTimeSession {
  final String id;
  final String userId;
  final int minutesAvailable;
  final int minutesUsed;
  final List<String> blockedAppPackages;
  final DateTime lastUpdated;

  ScreenTimeSession({
    required this.id,
    required this.userId,
    this.minutesAvailable = 0,
    this.minutesUsed = 0,
    this.blockedAppPackages = const [],
    required this.lastUpdated,
  });

  int get minutesRemaining => minutesAvailable - minutesUsed;
  bool get hasTimeRemaining => minutesRemaining > 0;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'minutesAvailable': minutesAvailable,
      'minutesUsed': minutesUsed,
      'blockedAppPackages': blockedAppPackages,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  factory ScreenTimeSession.fromMap(Map<String, dynamic> map) {
    return ScreenTimeSession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      minutesAvailable: map['minutesAvailable'] ?? 0,
      minutesUsed: map['minutesUsed'] ?? 0,
      blockedAppPackages: List<String>.from(map['blockedAppPackages'] ?? []),
      lastUpdated: DateTime.parse(map['lastUpdated']),
    );
  }

  ScreenTimeSession copyWith({
    String? id,
    String? userId,
    int? minutesAvailable,
    int? minutesUsed,
    List<String>? blockedAppPackages,
    DateTime? lastUpdated,
  }) {
    return ScreenTimeSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      minutesAvailable: minutesAvailable ?? this.minutesAvailable,
      minutesUsed: minutesUsed ?? this.minutesUsed,
      blockedAppPackages: blockedAppPackages ?? this.blockedAppPackages,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  ScreenTimeSession addMinutes(int minutes) {
    return copyWith(
      minutesAvailable: minutesAvailable + minutes,
      lastUpdated: DateTime.now(),
    );
  }

  ScreenTimeSession useMinutes(int minutes) {
    return copyWith(
      minutesUsed: minutesUsed + minutes,
      lastUpdated: DateTime.now(),
    );
  }
}
