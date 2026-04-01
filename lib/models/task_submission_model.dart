enum SubmissionStatus {
  pending,
  approved,
  rejected,
}

class TaskSubmissionModel {
  final String id;
  final String taskId;
  final String userId;
  final String photoUrl;
  final List<String> buddyIds;
  final Map<String, SubmissionStatus> buddyApprovals;
  final DateTime submittedAt;
  final SubmissionStatus status;
  final int screenTimeReward;

  // Denormalized for easy display without extra Firestore reads
  final String taskTitle;
  final String taskTargetApp;
  final String submitterName;
  final String submitterUsername;
  // Whether the user has seen the approval/rejection popup for this submission
  final bool isNotified;
  // Reason provided by the buddy when denying a submission
  final String rejectionReason;
  // ML Kit detected labels from the proof photo
  final List<String> mlLabels;
  // True when on-device AI matched the photo content to the task type
  final bool mlAutoVerified;

  TaskSubmissionModel({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.photoUrl,
    required this.buddyIds,
    this.buddyApprovals = const {},
    required this.submittedAt,
    this.status = SubmissionStatus.pending,
    required this.screenTimeReward,
    this.taskTitle = '',
    this.taskTargetApp = '',
    this.submitterName = '',
    this.submitterUsername = '',
    this.isNotified = false,
    this.rejectionReason = '',
    this.mlLabels = const [],
    this.mlAutoVerified = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'taskId': taskId,
      'userId': userId,
      'photoUrl': photoUrl,
      'buddyIds': buddyIds,
      'buddyApprovals': buddyApprovals.map(
        (key, value) => MapEntry(key, value.toString().split('.').last),
      ),
      'submittedAt': submittedAt.toIso8601String(),
      'status': status.toString().split('.').last,
      'screenTimeReward': screenTimeReward,
      'taskTitle': taskTitle,
      'taskTargetApp': taskTargetApp,
      'submitterName': submitterName,
      'submitterUsername': submitterUsername,
      'isNotified': isNotified,
      'rejectionReason': rejectionReason,
      'mlLabels': mlLabels,
      'mlAutoVerified': mlAutoVerified,
    };
  }

  factory TaskSubmissionModel.fromMap(Map<String, dynamic> map) {
    return TaskSubmissionModel(
      id: map['id'] ?? '',
      taskId: map['taskId'] ?? '',
      userId: map['userId'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      buddyIds: List<String>.from(map['buddyIds'] ?? []),
      buddyApprovals: (map['buddyApprovals'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              key,
              SubmissionStatus.values.firstWhere(
                (e) => e.toString().split('.').last == value,
                orElse: () => SubmissionStatus.pending,
              ),
            ),
          ) ??
          {},
      submittedAt: DateTime.parse(map['submittedAt']),
      status: SubmissionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (map['status'] ?? 'pending'),
        orElse: () => SubmissionStatus.pending,
      ),
      screenTimeReward: map['screenTimeReward'] ?? 0,
      taskTitle: map['taskTitle'] ?? '',
      taskTargetApp: map['taskTargetApp'] ?? '',
      submitterName: map['submitterName'] ?? '',
      submitterUsername: map['submitterUsername'] ?? '',
      isNotified: map['isNotified'] ?? false,
      rejectionReason: map['rejectionReason'] ?? '',
      mlLabels: List<String>.from(map['mlLabels'] ?? []),
      mlAutoVerified: map['mlAutoVerified'] ?? false,
    );
  }

  bool get isApproved => status == SubmissionStatus.approved;
  bool get isRejected => status == SubmissionStatus.rejected;

  TaskSubmissionModel copyWith({
    String? id,
    String? taskId,
    String? userId,
    String? photoUrl,
    List<String>? buddyIds,
    Map<String, SubmissionStatus>? buddyApprovals,
    DateTime? submittedAt,
    SubmissionStatus? status,
    int? screenTimeReward,
    String? taskTitle,
    String? taskTargetApp,
    String? submitterName,
    String? submitterUsername,
    bool? isNotified,
    String? rejectionReason,
    List<String>? mlLabels,
    bool? mlAutoVerified,
  }) {
    return TaskSubmissionModel(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      userId: userId ?? this.userId,
      photoUrl: photoUrl ?? this.photoUrl,
      buddyIds: buddyIds ?? this.buddyIds,
      buddyApprovals: buddyApprovals ?? this.buddyApprovals,
      submittedAt: submittedAt ?? this.submittedAt,
      status: status ?? this.status,
      screenTimeReward: screenTimeReward ?? this.screenTimeReward,
      taskTitle: taskTitle ?? this.taskTitle,
      taskTargetApp: taskTargetApp ?? this.taskTargetApp,
      submitterName: submitterName ?? this.submitterName,
      submitterUsername: submitterUsername ?? this.submitterUsername,
      isNotified: isNotified ?? this.isNotified,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      mlLabels: mlLabels ?? this.mlLabels,
      mlAutoVerified: mlAutoVerified ?? this.mlAutoVerified,
    );
  }
}
