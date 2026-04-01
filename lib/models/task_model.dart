class TaskModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final int screenTimeRewardMinutes;
  final String targetApp;
  final DateTime createdAt;
  final bool isActive;
  final String? category; // e.g. 'Exercise', 'School', 'Custom'

  TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.screenTimeRewardMinutes,
    required this.targetApp,
    required this.createdAt,
    this.isActive = true,
    this.category,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'screenTimeRewardMinutes': screenTimeRewardMinutes,
      'targetApp': targetApp,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
      'category': category,
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      screenTimeRewardMinutes: map['screenTimeRewardMinutes'] ?? 0,
      targetApp: map['targetApp'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
      isActive: map['isActive'] ?? true,
      category: map['category'],
    );
  }

  TaskModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    int? screenTimeRewardMinutes,
    String? targetApp,
    DateTime? createdAt,
    bool? isActive,
    String? category,
  }) {
    return TaskModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      screenTimeRewardMinutes:
          screenTimeRewardMinutes ?? this.screenTimeRewardMinutes,
      targetApp: targetApp ?? this.targetApp,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      category: category ?? this.category,
    );
  }
}
