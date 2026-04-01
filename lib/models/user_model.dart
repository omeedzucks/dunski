class UserModel {
  final String id;
  final String email;
  final String displayName;
  final String username; // unique handle, e.g. "omeed_k"
  final List<String> buddyIds;
  final String? fcmToken;
  final DateTime createdAt;
  final Map<String, int> appGoals; // appName -> daily minutes budget
  final bool isSolo;

  UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.username,
    this.buddyIds = const [],
    this.fcmToken,
    required this.createdAt,
    this.appGoals = const {},
    this.isSolo = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'username': username,
      'buddyIds': buddyIds,
      'fcmToken': fcmToken,
      'createdAt': createdAt.toIso8601String(),
      'appGoals': appGoals,
      'isSolo': isSolo,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final rawGoals = map['appGoals'];
    final Map<String, int> goals = {};
    if (rawGoals is Map) {
      rawGoals.forEach((k, v) {
        goals[k.toString()] = (v as num).toInt();
      });
    }

    return UserModel(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      username: map['username'] ?? '',
      buddyIds: List<String>.from(map['buddyIds'] ?? []),
      fcmToken: map['fcmToken'],
      createdAt: DateTime.parse(map['createdAt']),
      appGoals: goals,
      isSolo: map['isSolo'] ?? false,
    );
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? username,
    List<String>? buddyIds,
    String? fcmToken,
    DateTime? createdAt,
    Map<String, int>? appGoals,
    bool? isSolo,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      buddyIds: buddyIds ?? this.buddyIds,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt ?? this.createdAt,
      appGoals: appGoals ?? this.appGoals,
      isSolo: isSolo ?? this.isSolo,
    );
  }
}
