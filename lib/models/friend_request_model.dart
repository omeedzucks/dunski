enum FriendRequestStatus { pending, accepted, denied }

class FriendRequestModel {
  final String id;
  final String fromUserId;
  final String fromUsername;
  final String fromName;
  final String toUserId;
  final String toUsername;
  final FriendRequestStatus status;
  final DateTime createdAt;

  FriendRequestModel({
    required this.id,
    required this.fromUserId,
    required this.fromUsername,
    required this.fromName,
    required this.toUserId,
    required this.toUsername,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fromUserId': fromUserId,
      'fromUsername': fromUsername,
      'fromName': fromName,
      'toUserId': toUserId,
      'toUsername': toUsername,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory FriendRequestModel.fromMap(Map<String, dynamic> map) {
    return FriendRequestModel(
      id: map['id'] as String,
      fromUserId: map['fromUserId'] as String,
      fromUsername: map['fromUsername'] as String,
      fromName: map['fromName'] as String,
      toUserId: map['toUserId'] as String,
      toUsername: map['toUsername'] as String,
      status: FriendRequestStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => FriendRequestStatus.pending,
      ),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  FriendRequestModel copyWith({
    String? id,
    String? fromUserId,
    String? fromUsername,
    String? fromName,
    String? toUserId,
    String? toUsername,
    FriendRequestStatus? status,
    DateTime? createdAt,
  }) {
    return FriendRequestModel(
      id: id ?? this.id,
      fromUserId: fromUserId ?? this.fromUserId,
      fromUsername: fromUsername ?? this.fromUsername,
      fromName: fromName ?? this.fromName,
      toUserId: toUserId ?? this.toUserId,
      toUsername: toUsername ?? this.toUsername,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
