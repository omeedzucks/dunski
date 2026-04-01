import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';
import '../models/task_submission_model.dart';
import '../models/screen_time_session.dart';
import '../models/user_model.dart';
import '../models/friend_request_model.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Tasks
  Future<void> createTask(TaskModel task) async {
    await _firestore.collection('tasks').doc(task.id).set(task.toMap());
  }

  Future<void> updateTask(TaskModel task) async {
    await _firestore.collection('tasks').doc(task.id).update(task.toMap());
  }

  Future<void> deleteTask(String taskId) async {
    await _firestore.collection('tasks').doc(taskId).delete();
  }

  Stream<List<TaskModel>> getUserTasks(String userId) {
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskModel.fromMap(doc.data()))
            .toList());
  }

  // Task Submissions
  Future<void> createTaskSubmission(TaskSubmissionModel submission) async {
    await _firestore
        .collection('task_submissions')
        .doc(submission.id)
        .set(submission.toMap());
  }

  Future<void> updateTaskSubmission(TaskSubmissionModel submission) async {
    await _firestore
        .collection('task_submissions')
        .doc(submission.id)
        .update(submission.toMap());
  }

  Stream<List<TaskSubmissionModel>> getPendingApprovals(String buddyId) {
    return _firestore
        .collection('task_submissions')
        .where('buddyIds', arrayContains: buddyId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TaskSubmissionModel.fromMap(doc.data()))
            .where((submission) =>
                submission.status == SubmissionStatus.pending &&
                !submission.buddyApprovals.containsKey(buddyId))
            .toList());
  }

  Stream<List<TaskSubmissionModel>> getUserSubmissions(String userId) {
    return _firestore
        .collection('task_submissions')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final results = snapshot.docs
              .map((doc) => TaskSubmissionModel.fromMap(doc.data()))
              .toList();
          results.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
          return results;
        });
  }

  // Screen Time
  Future<void> updateScreenTimeSession(ScreenTimeSession session) async {
    await _firestore
        .collection('screen_time_sessions')
        .doc(session.id)
        .set(session.toMap());
  }

  Future<ScreenTimeSession?> getScreenTimeSession(String userId) async {
    final doc =
        await _firestore.collection('screen_time_sessions').doc(userId).get();
    if (!doc.exists) return null;
    return ScreenTimeSession.fromMap(doc.data()!);
  }

  Stream<ScreenTimeSession?> watchScreenTimeSession(String userId) {
    return _firestore
        .collection('screen_time_sessions')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return ScreenTimeSession.fromMap(doc.data()!);
    });
  }

  // Buddies
  Future<void> addBuddy(String userId, String buddyId) async {
    await _firestore.collection('users').doc(userId).update({
      'buddyIds': FieldValue.arrayUnion([buddyId])
    });
  }

  Future<void> removeBuddy(String userId, String buddyId) async {
    await _firestore.collection('users').doc(userId).update({
      'buddyIds': FieldValue.arrayRemove([buddyId])
    });
  }

  Future<List<UserModel>> getBuddies(List<String> buddyIds) async {
    if (buddyIds.isEmpty) return [];

    final docs = await _firestore
        .collection('users')
        .where(FieldPath.documentId, whereIn: buddyIds)
        .get();

    return docs.docs.map((doc) => UserModel.fromMap(doc.data())).toList();
  }

  // ── Submission approval ──────────────────────────────────────────────────

  /// Stream of submissions where [buddyId] is listed and hasn't voted yet.
  Stream<List<TaskSubmissionModel>> getSubmissionsAsBuddy(String buddyId) {
    return _firestore
        .collection('task_submissions')
        .where('buddyIds', arrayContains: buddyId)
        .snapshots()
        .map((snapshot) {
          final results = snapshot.docs
              .map((doc) => TaskSubmissionModel.fromMap(doc.data()))
              .where((s) =>
                  s.status == SubmissionStatus.pending &&
                  !s.buddyApprovals.containsKey(buddyId))
              .toList();
          results.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
          return results;
        });
  }

  /// Mark a submission's approval popup as seen so it doesn't show again.
  Future<void> markSubmissionNotified(String submissionId) async {
    await _firestore
        .collection('task_submissions')
        .doc(submissionId)
        .update({'isNotified': true});
  }

  /// Approve a submission — any single approval = task is approved.
  Future<void> approveSubmission(
      String submissionId, String buddyId) async {
    await _firestore
        .collection('task_submissions')
        .doc(submissionId)
        .update({
      'buddyApprovals.$buddyId': 'approved',
      'status': 'approved',
    });
  }

  /// Deny a submission — marks status rejected and stores the reason.
  Future<void> denySubmission(
      String submissionId, String buddyId, String reason) async {
    await _firestore
        .collection('task_submissions')
        .doc(submissionId)
        .update({
      'buddyApprovals.$buddyId': 'rejected',
      'status': 'rejected',
      'rejectionReason': reason,
      'isNotified': false, // so the owner sees the rejection popup
    });
  }

  // ── Friend Requests ──────────────────────────────────────────────────────

  Future<void> sendFriendRequest(FriendRequestModel request) async {
    await _firestore
        .collection('friend_requests')
        .doc(request.id)
        .set(request.toMap());
  }

  Future<FriendRequestModel?> getPendingRequest(
      String fromUserId, String toUserId) async {
    final q = await _firestore
        .collection('friend_requests')
        .where('fromUserId', isEqualTo: fromUserId)
        .where('toUserId', isEqualTo: toUserId)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();
    if (q.docs.isEmpty) return null;
    return FriendRequestModel.fromMap(q.docs.first.data());
  }

  Stream<List<FriendRequestModel>> getIncomingRequests(String userId) {
    return _firestore
        .collection('friend_requests')
        .where('toUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
          final results = snap.docs
              .map((d) => FriendRequestModel.fromMap(d.data()))
              .toList();
          results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return results;
        });
  }

  Future<void> acceptFriendRequest(FriendRequestModel request) async {
    final batch = _firestore.batch();
    batch.update(
      _firestore.collection('friend_requests').doc(request.id),
      {'status': 'accepted'},
    );
    batch.update(
      _firestore.collection('users').doc(request.toUserId),
      {'buddyIds': FieldValue.arrayUnion([request.fromUserId])},
    );
    batch.update(
      _firestore.collection('users').doc(request.fromUserId),
      {'buddyIds': FieldValue.arrayUnion([request.toUserId])},
    );
    await batch.commit();
  }

  Future<void> denyFriendRequest(String requestId) async {
    await _firestore
        .collection('friend_requests')
        .doc(requestId)
        .update({'status': 'denied'});
  }

  // ── Productivity ─────────────────────────────────────────────────────────

  /// Stream of approved submission counts grouped by day for the last [days] days.
  Stream<Map<DateTime, int>> getApprovedSubmissionsByDay(
      String userId, {int days = 30}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return _firestore
        .collection('task_submissions')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((snap) {
          final Map<DateTime, int> result = {};
          for (final doc in snap.docs) {
            final sub = TaskSubmissionModel.fromMap(doc.data());
            if (sub.submittedAt.isAfter(cutoff)) {
              final day = DateTime(
                  sub.submittedAt.year,
                  sub.submittedAt.month,
                  sub.submittedAt.day);
              result[day] = (result[day] ?? 0) + 1;
            }
          }
          return result;
        });
  }

  // ── Users ────────────────────────────────────────────────────────────────

  Future<UserModel?> findUserByEmail(String email) async {
    final query = await _firestore
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return UserModel.fromMap(query.docs.first.data());
  }

  Future<UserModel?> findUserByUsername(String username) async {
    final query = await _firestore
        .collection('users')
        .where('username', isEqualTo: username.toLowerCase().trim())
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return UserModel.fromMap(query.docs.first.data());
  }

  Future<bool> isUsernameAvailable(String username) async {
    final query = await _firestore
        .collection('users')
        .where('username', isEqualTo: username.toLowerCase().trim())
        .limit(1)
        .get();
    return query.docs.isEmpty;
  }
}
