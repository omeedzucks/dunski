import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/task_model.dart';
import '../../models/task_submission_model.dart';
import '../../models/user_model.dart';
import '../../models/friend_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../auth/login_screen.dart';
import '../onboarding/add_buddy_screen.dart';
import '../tasks/create_task_screen.dart';
import '../tasks/task_submission_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

// ── Shared category lookup ────────────────────────────────────────────────────
const _kCategories = [
  {'name': 'Exercise', 'icon': Icons.fitness_center, 'bg': Color(0xFFE8F5E9), 'accent': Color(0xFF4CAF50)},
  {'name': 'School', 'icon': Icons.school, 'bg': Color(0xFFE3F2FD), 'accent': Color(0xFF2196F3)},
  {'name': 'Work', 'icon': Icons.work_outline, 'bg': Color(0xFFF3E5F5), 'accent': Color(0xFF9C27B0)},
  {'name': 'Reading', 'icon': Icons.menu_book, 'bg': Color(0xFFFFF3E0), 'accent': Color(0xFFFF9800)},
  {'name': 'Chores', 'icon': Icons.cleaning_services, 'bg': Color(0xFFEFEBE9), 'accent': Color(0xFF795548)},
  {'name': 'Meditation', 'icon': Icons.self_improvement, 'bg': Color(0xFFE0F7FA), 'accent': Color(0xFF00BCD4)},
  {'name': 'Creative', 'icon': Icons.palette, 'bg': Color(0xFFFBE9E7), 'accent': Color(0xFFFF5722)},
  {'name': 'Health', 'icon': Icons.favorite, 'bg': Color(0xFFFFEBEE), 'accent': Color(0xFFF44336)},
  {'name': 'Finance', 'icon': Icons.account_balance_wallet, 'bg': Color(0xFFECEFF1), 'accent': Color(0xFF607D8B)},
  {'name': 'Social', 'icon': Icons.people, 'bg': Color(0xFFFCE4EC), 'accent': Color(0xFFE91E63)},
];

Map<String, dynamic> _catData(String? name) {
  if (name == null || name == 'General') {
    return {'icon': Icons.task_alt, 'bg': const Color(0xFFFFF0E8), 'accent': kPrimary};
  }
  return _kCategories.firstWhere(
    (c) => c['name'] == name,
    orElse: () => {'icon': Icons.task_alt, 'bg': const Color(0xFFFFF0E8), 'accent': kPrimary},
  );
}

// ── HomeScreen shell ──────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  StreamSubscription<List<TaskSubmissionModel>>? _approvalSub;
  bool _processingApprovals = false;

  @override
  void initState() {
    super.initState();
    _listenForApprovals();
  }

  @override
  void dispose() {
    _approvalSub?.cancel();
    super.dispose();
  }

  void _listenForApprovals() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _approvalSub =
        DatabaseService().getUserSubmissions(user.uid).listen((submissions) {
      if (_processingApprovals) return;
      final unnotifiedApproved =
          submissions.where((s) => s.isApproved && !s.isNotified).toList();
      final unnotifiedRejected =
          submissions.where((s) => s.isRejected && !s.isNotified).toList();
      if ((unnotifiedApproved.isNotEmpty || unnotifiedRejected.isNotEmpty) &&
          mounted) {
        _showNotificationDialogsSequentially(
            unnotifiedApproved, unnotifiedRejected);
      }
    });
  }

  Future<void> _showNotificationDialogsSequentially(
      List<TaskSubmissionModel> approved,
      List<TaskSubmissionModel> rejected) async {
    _processingApprovals = true;
    for (final s in approved) {
      await DatabaseService().markSubmissionNotified(s.id);
      if (!mounted) break;
      await _showApprovalDialog(s);
    }
    for (final s in rejected) {
      await DatabaseService().markSubmissionNotified(s.id);
      if (!mounted) break;
      await _showRejectionDialog(s);
    }
    _processingApprovals = false;
  }

  Future<void> _showApprovalDialog(TaskSubmissionModel s) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: Colors.green, size: 40),
            ),
            const SizedBox(height: 16),
            const Text('Task Approved!',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            const SizedBox(height: 8),
            Text('"${s.taskTitle}"',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 14)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '+${s.screenTimeReward} min of ${s.taskTargetApp}',
                style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Awesome!',
                  style: TextStyle(
                      color: kPrimary, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRejectionDialog(TaskSubmissionModel s) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cancel_rounded,
                  color: Colors.red, size: 40),
            ),
            const SizedBox(height: 16),
            const Text('Task Denied',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 20)),
            const SizedBox(height: 8),
            Text('"${s.taskTitle}"',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 14)),
            if (s.rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.format_quote_rounded,
                        color: Colors.red.shade300, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.rejectionReason,
                        style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                            fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Okay',
                  style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _onFabPressed() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateTaskScreen()),
    );
  }

  void _showNotificationPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NotificationPanel(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(
        onProfileTap: () => setState(() => _currentIndex = 3),
        onNotificationTap: () => _showNotificationPanel(context),
      ),
      const BuddiesTab(),
      const TasksTab(),
      const ProfileTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FF),
      body: pages[_currentIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: _onFabPressed,
        backgroundColor: kPrimary,
        elevation: 6,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        color: Colors.white,
        elevation: 12,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.home_rounded, Icons.home_outlined, 0, 'Home'),
              _navItem(Icons.people_rounded,
                  Icons.people_outline_rounded, 1, 'Buddies'),
              const SizedBox(width: 52),
              _navItem(
                  Icons.list_alt_rounded, Icons.list_alt_outlined, 2, 'Tasks'),
              _navItem(
                  Icons.person_rounded, Icons.person_outlined, 3, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData activeIcon, IconData inactiveIcon, int index,
      String label) {
    final selected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : inactiveIcon,
                color: selected ? kPrimary : Colors.grey.shade400, size: 24),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.normal,
                  color: selected ? kPrimary : Colors.grey.shade400,
                )),
          ],
        ),
      ),
    );
  }
}

// ── Notification Panel ────────────────────────────────────────────────────────

class _NotificationPanel extends StatelessWidget {
  const _NotificationPanel();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();
    final uid = user.uid;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle bar
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Notifications',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E))),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                children: [
                  // ── Buddy Requests ──
                  _SectionHeader(
                      icon: Icons.people_rounded,
                      label: 'Buddy Requests'),
                  const SizedBox(height: 10),
                  StreamBuilder<List<FriendRequestModel>>(
                    stream: DatabaseService().getIncomingRequests(uid),
                    builder: (context, snap) {
                      final requests = snap.data ?? [];
                      if (requests.isEmpty) {
                        return _emptyChip('No pending buddy requests');
                      }
                      return Column(
                        children: requests
                            .map((r) => Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 10),
                                  child: _RequestCard(request: r),
                                ))
                            .toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // ── Pending Approvals (tasks sent to you) ──
                  _SectionHeader(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Pending Approvals'),
                  const SizedBox(height: 10),
                  StreamBuilder<List<TaskSubmissionModel>>(
                    stream:
                        DatabaseService().getSubmissionsAsBuddy(uid),
                    builder: (context, snap) {
                      final items = snap.data ?? [];
                      if (items.isEmpty) {
                        return _emptyChip('No tasks waiting on you');
                      }
                      return Column(
                        children: items
                            .map((s) => Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 10),
                                  child: _CompactApprovalCard(
                                      submission: s, buddyId: uid),
                                ))
                            .toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // ── Your Approved / Rejected Tasks ──
                  _SectionHeader(
                      icon: Icons.task_alt_rounded,
                      label: 'Your Task Activity'),
                  const SizedBox(height: 10),
                  StreamBuilder<List<TaskSubmissionModel>>(
                    stream: DatabaseService().getUserSubmissions(uid),
                    builder: (context, snap) {
                      final all = snap.data ?? [];
                      // Show last 7 days approved/rejected
                      final cutoff = DateTime.now()
                          .subtract(const Duration(days: 7));
                      final recent = all
                          .where((s) =>
                              (s.isApproved || s.isRejected) &&
                              s.submittedAt.isAfter(cutoff))
                          .take(10)
                          .toList();
                      if (recent.isEmpty) {
                        return _emptyChip('No recent task activity');
                      }
                      return Column(
                        children: recent
                            .map((s) => Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 10),
                                  child: _ActivityChip(submission: s),
                                ))
                            .toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyChip(String msg) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(msg,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
      );
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionHeader({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, color: kPrimary, size: 18),
      const SizedBox(width: 6),
      Text(label,
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF1A1A2E))),
    ]);
  }
}

// Compact approval card for the notification panel (approve/deny inline)
class _CompactApprovalCard extends StatefulWidget {
  final TaskSubmissionModel submission;
  final String buddyId;
  const _CompactApprovalCard(
      {required this.submission, required this.buddyId});

  @override
  State<_CompactApprovalCard> createState() => _CompactApprovalCardState();
}

class _CompactApprovalCardState extends State<_CompactApprovalCard> {
  bool _isActing = false;
  bool? _acted;

  Future<void> _approve() async {
    setState(() => _isActing = true);
    try {
      await DatabaseService()
          .approveSubmission(widget.submission.id, widget.buddyId);
      if (mounted) setState(() => _acted = true);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _deny() async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reason for denial',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: TextField(
          controller: reasonController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Optional reason...',
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, reasonController.text.trim()),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                elevation: 0),
            child: const Text('Deny'),
          ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    setState(() => _isActing = true);
    try {
      await DatabaseService().denySubmission(
          widget.submission.id, widget.buddyId, reason);
      if (mounted) setState(() => _acted = false);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  void _showReviewDialog(BuildContext ctx) {
    final s = widget.submission;
    showDialog(
      context: ctx,
      builder: (dialogCtx) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Photo
            if (s.photoUrl.isNotEmpty)
              Image.network(
                s.photoUrl,
                width: double.infinity,
                height: 260,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : SizedBox(
                        height: 260,
                        child: const Center(
                            child: CircularProgressIndicator()),
                      ),
                errorBuilder: (_, error, stack) => Container(
                  height: 200,
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image_rounded,
                      size: 48, color: Colors.grey),
                ),
              )
            else
              Container(
                height: 200,
                color: Colors.grey.shade200,
                child: const Center(
                  child: Icon(Icons.image_not_supported_rounded,
                      size: 48, color: Colors.grey),
                ),
              ),
            // Info
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.submitterName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('@${s.submitterUsername}',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 13)),
                  const SizedBox(height: 10),
                  Text(s.taskTitle,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  Text('+${s.screenTimeReward} min screen time',
                      style: TextStyle(
                          color: Colors.green.shade600, fontSize: 12)),
                  // ML labels
                  if (s.mlLabels.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      Icon(
                        s.mlAutoVerified
                            ? Icons.verified_rounded
                            : Icons.psychology_rounded,
                        size: 13,
                        color: s.mlAutoVerified
                            ? Colors.green.shade600
                            : Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        s.mlAutoVerified ? 'AI Verified' : 'AI detected:',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: s.mlAutoVerified
                              ? Colors.green.shade600
                              : Colors.grey.shade600,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: s.mlLabels.take(5).map((label) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: s.mlAutoVerified
                                ? Colors.green.withValues(alpha: 0.08)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: s.mlAutoVerified
                                    ? Colors.green.withValues(alpha: 0.25)
                                    : Colors.grey.shade200),
                          ),
                          child: Text(label,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: s.mlAutoVerified
                                      ? Colors.green.shade700
                                      : Colors.grey.shade700)),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            // Buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      _deny();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Deny'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogCtx);
                      _approve();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Approve'),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.submission;
    return GestureDetector(
      onTap: (_acted != null || _isActing)
          ? null
          : () => _showReviewDialog(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.grey.shade100, blurRadius: 8, spreadRadius: 2)
          ],
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: kPrimary.withValues(alpha: 0.12),
            child: Text(
              s.submitterName.isNotEmpty
                  ? s.submitterName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.taskTitle,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                Text('@${s.submitterUsername}',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 11)),
              ],
            ),
          ),
          if (_acted != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (_acted! ? Colors.green : Colors.red)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(_acted! ? 'Approved' : 'Denied',
                  style: TextStyle(
                      color: _acted! ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 11)),
            )
          else if (_isActing)
            const SizedBox(
                width: 16,
                height: 16,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: kPrimary))
          else
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.photo_camera_rounded,
                  color: kPrimary.withValues(alpha: 0.6), size: 14),
              const SizedBox(width: 4),
              Text('Tap to review',
                  style: TextStyle(
                      color: kPrimary.withValues(alpha: 0.7),
                      fontSize: 11,
                      fontWeight: FontWeight.w500)),
            ]),
        ]),
      ),
    );
  }
}

// Small chip showing approved/rejected status for user's own submissions
class _ActivityChip extends StatelessWidget {
  final TaskSubmissionModel submission;
  const _ActivityChip({required this.submission});

  @override
  Widget build(BuildContext context) {
    final approved = submission.isApproved;
    final color = approved ? Colors.green : Colors.red;
    final icon =
        approved ? Icons.check_circle_rounded : Icons.cancel_rounded;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(submission.taskTitle,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Color(0xFF1A1A2E))),
        ),
        if (approved)
          Text('+${submission.screenTimeReward}m',
              style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12))
        else
          Text('Denied',
              style: TextStyle(
                  color: Colors.red.shade400,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
      ]),
    );
  }
}

// ── Dashboard Tab ─────────────────────────────────────────────────────────────

class DashboardTab extends StatelessWidget {
  final VoidCallback? onProfileTap;
  final VoidCallback? onNotificationTap;
  const DashboardTab({super.key, this.onProfileTap, this.onNotificationTap});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? 'User';
    final uid = user?.uid ?? '';

    return SafeArea(
      child: StreamBuilder<List<TaskModel>>(
        stream: DatabaseService().getUserTasks(uid),
        builder: (context, taskSnap) {
          final tasks = taskSnap.data ?? [];

          // Group by category (or 'General' if none)
          final Map<String, List<TaskModel>> catGroups = {};
          for (final t in tasks) {
            catGroups.putIfAbsent(t.category ?? 'General', () => []).add(t);
          }

          // Quick wins: tasks with ≤ 15 min reward
          final quickWins = tasks
              .where((t) => t.screenTimeRewardMinutes <= 15)
              .take(5)
              .toList();

          return StreamBuilder<List<TaskSubmissionModel>>(
            stream: DatabaseService().getUserSubmissions(uid),
            builder: (context, subSnap) {
              final submissions = subSnap.data ?? [];
              final today = DateTime.now();
              final completedToday = submissions
                  .where((s) =>
                      s.isApproved &&
                      s.submittedAt.year == today.year &&
                      s.submittedAt.month == today.month &&
                      s.submittedAt.day == today.day)
                  .length;

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildHeader(uid, name, onProfileTap, onNotificationTap),
                    const SizedBox(height: 20),
                    _buildProgressCard(tasks, completedToday),
                    const SizedBox(height: 24),
                    _buildInProgress(context, tasks, submissions),
                    if (quickWins.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildKnockEmOut(context, quickWins, submissions),
                    ],
                    const SizedBox(height: 24),
                    _buildCategoryGroups(context, catGroups),
                    const SizedBox(height: 100),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(String uid, String fallbackName,
      VoidCallback? onProfileTap, VoidCallback? onNotificationTap) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data() as Map<String, dynamic>?;
        final name = (data?['displayName'] as String?)?.isNotEmpty == true
            ? data!['displayName'] as String
            : snap.hasData
                ? (fallbackName.isNotEmpty ? fallbackName : 'User')
                : '';
        return Row(
          children: [
            // Tapping avatar/name navigates to Profile tab
            GestureDetector(
              onTap: onProfileTap,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: kPrimary.withValues(alpha: 0.15),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '·',
                      style: const TextStyle(
                          color: kPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hello!',
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 13)),
                      Text(name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFF1A1A2E))),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Bell with badge
            StreamBuilder<List<FriendRequestModel>>(
              stream: DatabaseService().getIncomingRequests(uid),
              builder: (context, reqSnap) {
                return StreamBuilder<List<TaskSubmissionModel>>(
                  stream: DatabaseService().getSubmissionsAsBuddy(uid),
                  builder: (context, subSnap) {
                    final badgeCount = (reqSnap.data?.length ?? 0) +
                        (subSnap.data?.length ?? 0);
                    return GestureDetector(
                      onTap: onNotificationTap,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A2E),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.notifications_rounded,
                                color: Colors.white, size: 20),
                          ),
                          if (badgeCount > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildProgressCard(List<TaskModel> tasks, int completedToday) {
    final total = tasks.length;
    final pct = total == 0 ? 0.0 : (completedToday / total).clamp(0.0, 1.0);
    final pctLabel = total == 0 ? '–' : '$completedToday/$total';
    final msg = total == 0
        ? 'Add your first task to get started!'
        : completedToday == 0
            ? 'Complete tasks to earn\nscreen time today!'
            : completedToday >= total
                ? 'All tasks done today!'
                : '$completedToday of $total tasks\ncompleted today!';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5C52D5), Color(0xFF8B7FF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(msg,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        height: 1.4)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('View Tasks',
                          style: TextStyle(
                              color: kPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                    ),
                    const SizedBox(width: 10),
                    Text('$total task${total != 1 ? 's' : ''}',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 78,
            height: 78,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: pct,
                  strokeWidth: 7,
                  backgroundColor:
                      Colors.white.withValues(alpha: 0.25),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white),
                ),
                Text(pctLabel,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── In Progress ─────────────────────────────────────────────────────────────

  Widget _buildInProgress(BuildContext context, List<TaskModel> tasks,
      List<TaskSubmissionModel> submissions) {
    final today = DateTime.now();
    // Filter out tasks approved today — they're done
    final activeTasks = tasks.where((t) => !submissions.any((s) =>
        s.taskId == t.id &&
        s.isApproved &&
        s.submittedAt.year == today.year &&
        s.submittedAt.month == today.month &&
        s.submittedAt.day == today.day)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('In Progress', activeTasks.length),
        const SizedBox(height: 14),
        activeTasks.isEmpty
            ? _emptyCard(tasks.isEmpty
                ? 'No tasks yet — tap + to create one!'
                : 'All tasks done today!')
            : SizedBox(
                height: 150,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: activeTasks.length,
                  itemBuilder: (context, i) {
                    final t = activeTasks[i];
                    final cat = _catData(t.category);
                    final isPending = submissions.any((s) =>
                        s.taskId == t.id &&
                        s.status == SubmissionStatus.pending);
                    return _inProgressCard(
                      context: context,
                      task: t,
                      bg: cat['bg'] as Color,
                      accent: cat['accent'] as Color,
                      icon: cat['icon'] as IconData,
                      isPending: isPending,
                    );
                  },
                ),
              ),
      ],
    );
  }

  Widget _inProgressCard({
    required BuildContext context,
    required TaskModel task,
    required Color bg,
    required Color accent,
    required IconData icon,
    bool isPending = false,
  }) {
    return GestureDetector(
      onTap: isPending
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => TaskSubmissionScreen(task: task)),
              ),
      child: Container(
        width: 164,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isPending ? Colors.grey.shade100 : bg,
          borderRadius: BorderRadius.circular(18),
          border: isPending
              ? Border.all(color: Colors.orange.shade200, width: 1.5)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                      isPending ? 'Waiting...' : (task.category ?? task.targetApp),
                      style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                ),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: isPending
                        ? Colors.orange.withValues(alpha: 0.18)
                        : accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                      isPending ? Icons.hourglass_top_rounded : icon,
                      size: 14,
                      color: isPending ? Colors.orange : accent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(task.title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF1A1A2E)),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('+${task.screenTimeRewardMinutes}m ${task.targetApp}',
                  style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 10),
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: 0.5,
                minHeight: 4,
                backgroundColor: accent.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Knock Em Out ─────────────────────────────────────────────────────────────

  Widget _buildKnockEmOut(BuildContext context, List<TaskModel> tasks,
      List<TaskSubmissionModel> submissions) {
    final today = DateTime.now();
    final activeTasks = tasks.where((t) => !submissions.any((s) =>
        s.taskId == t.id &&
        s.isApproved &&
        s.submittedAt.year == today.year &&
        s.submittedAt.month == today.month &&
        s.submittedAt.day == today.day)).toList();

    if (activeTasks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _sectionHeader('Knock Em Out', activeTasks.length),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF9800).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('≤ 15 min',
                  style: TextStyle(
                      color: Color(0xFFFF9800),
                      fontWeight: FontWeight.bold,
                      fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('Quick tasks you can smash right now',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        const SizedBox(height: 12),
        ...activeTasks.map((t) {
          final isPending = submissions.any((s) =>
              s.taskId == t.id && s.status == SubmissionStatus.pending);
          return _quickTaskRow(context, t, isPending: isPending);
        }),
      ],
    );
  }

  Widget _quickTaskRow(BuildContext context, TaskModel task,
      {bool isPending = false}) {
    final cat = _catData(task.category);
    final accent = cat['accent'] as Color;
    final bg = cat['bg'] as Color;
    final icon = cat['icon'] as IconData;
    return GestureDetector(
      onTap: isPending
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => TaskSubmissionScreen(task: task)),
              ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isPending ? Colors.grey.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: isPending
              ? Border.all(color: Colors.orange.shade200, width: 1.5)
              : null,
          boxShadow: isPending
              ? null
              : [
                  BoxShadow(
                      color: Colors.grey.shade100,
                      blurRadius: 6,
                      spreadRadius: 1),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: isPending ? Colors.orange.shade50 : bg,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(
                  isPending ? Icons.hourglass_top_rounded : icon,
                  color: isPending ? Colors.orange : accent,
                  size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isPending
                              ? Colors.grey.shade400
                              : const Color(0xFF1A1A2E))),
                  if (isPending)
                    Text('Waiting for approval',
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.orange.shade400,
                            fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            if (!isPending)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: kPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: kPrimary, size: 13),
                    const SizedBox(width: 2),
                    Text('+${task.screenTimeRewardMinutes}m',
                        style: const TextStyle(
                            color: kPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Task Groups by Category ───────────────────────────────────────────────

  Widget _buildCategoryGroups(
      BuildContext context, Map<String, List<TaskModel>> groups) {
    final entries = groups.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Task Groups', entries.length),
        const SizedBox(height: 14),
        if (entries.isEmpty)
          Text('Create tasks to see groups here',
              style:
                  TextStyle(color: Colors.grey.shade500, fontSize: 13))
        else
          ...entries.map((e) {
            final cat = _catData(e.key == 'General' ? null : e.key);
            final progress =
                (0.4 + e.value.length * 0.12).clamp(0.0, 0.95);
            return _categoryGroupCard(
              context: context,
              name: e.key,
              tasks: e.value,
              bg: cat['bg'] as Color,
              accent: cat['accent'] as Color,
              icon: cat['icon'] as IconData,
              progress: progress,
            );
          }),
      ],
    );
  }

  Widget _categoryGroupCard({
    required BuildContext context,
    required String name,
    required List<TaskModel> tasks,
    required Color bg,
    required Color accent,
    required IconData icon,
    required double progress,
  }) {
    return GestureDetector(
      onTap: () => _showGroupSheet(context, name, tasks, accent, icon),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 8,
                spreadRadius: 2),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF1A1A2E))),
                  Text('${tasks.length} task${tasks.length != 1 ? 's' : ''}',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 12)),
                ],
              ),
            ),
            SizedBox(
              width: 50,
              height: 50,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 4.5,
                    backgroundColor: accent.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                  Text('${(progress * 100).round()}%',
                      style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showGroupSheet(BuildContext context, String groupName,
      List<TaskModel> tasks, Color accent, IconData icon) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, ctrl) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(groupName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xFF1A1A2E))),
                    const Spacer(),
                    Text('${tasks.length} tasks',
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 13)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: ctrl,
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = tasks[i];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) =>
                                TaskSubmissionScreen(task: t)));
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(t.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: Color(0xFF1A1A2E))),
                                  const SizedBox(height: 3),
                                  Text(
                                      'Earns ${t.screenTimeRewardMinutes}m on ${t.targetApp}',
                                      style: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text('Do it →',
                                  style: TextStyle(
                                      color: accent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, int count) {
    return Row(
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E))),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: kPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text('$count',
              style: const TextStyle(
                  color: kPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
        ),
      ],
    );
  }

  Widget _emptyCard(String msg) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Center(
        child: Text(msg,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
      ),
    );
  }
}

class _ApprovalCard extends StatefulWidget {
  final TaskSubmissionModel submission;
  final String buddyId;
  const _ApprovalCard({required this.submission, required this.buddyId});

  @override
  State<_ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends State<_ApprovalCard> {
  bool _isActing = false;
  bool? _acted; // null=pending, true=approved, false=denied

  Future<void> _approve() async {
    setState(() => _isActing = true);
    try {
      await DatabaseService()
          .approveSubmission(widget.submission.id, widget.buddyId);
      if (mounted) setState(() => _acted = true);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _deny() async {
    // Ask the buddy for a reason before submitting the denial
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reason for Denial',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Let them know why you\'re denying this task.',
              style:
                  TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              autofocus: true,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g. "The photo is blurry..."',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text('Cancel',
                style: TextStyle(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            onPressed: () {
              final text = reasonController.text.trim();
              if (text.isEmpty) return;
              Navigator.of(ctx).pop(text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Deny'),
          ),
        ],
      ),
    );

    // User cancelled the dialog — do nothing
    if (reason == null || !mounted) return;

    setState(() => _isActing = true);
    try {
      await DatabaseService()
          .denySubmission(widget.submission.id, widget.buddyId, reason);
      if (mounted) setState(() => _acted = false);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.submission;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 10,
              spreadRadius: 2),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo
          if (s.photoUrl.isNotEmpty)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: Image.network(
                s.photoUrl,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : Container(
                        height: 200,
                        color: Colors.grey.shade100,
                        child: const Center(
                            child:
                                CircularProgressIndicator(color: kPrimary))),
                errorBuilder: (_, e, s) => Container(
                  height: 100,
                  color: Colors.grey.shade100,
                  child: const Center(
                      child: Icon(Icons.broken_image_rounded,
                          color: Colors.grey)),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Submitter + reward
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: kPrimary.withValues(alpha: 0.12),
                      child: Text(
                        s.submitterName.isNotEmpty
                            ? s.submitterName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                            color: kPrimary, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              s.submitterName.isNotEmpty
                                  ? s.submitterName
                                  : 'Unknown',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF1A1A2E))),
                          if (s.submitterUsername.isNotEmpty)
                            Text('@${s.submitterUsername}',
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: kPrimary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bolt_rounded,
                              color: kPrimary, size: 13),
                          const SizedBox(width: 2),
                          Text('+${s.screenTimeReward}m',
                              style: const TextStyle(
                                  color: kPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Task info
                Text(
                    s.taskTitle.isNotEmpty ? s.taskTitle : 'Task Submission',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF1A1A2E))),
                if (s.taskTargetApp.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                      'Earns ${s.screenTimeReward}min on ${s.taskTargetApp}',
                      style: TextStyle(
                          color: Colors.grey.shade500, fontSize: 13)),
                ],
                const SizedBox(height: 16),

                // Buttons / result
                if (_acted != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _acted!
                          ? Colors.green.withValues(alpha: 0.08)
                          : Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _acted!
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: _acted! ? Colors.green : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _acted! ? 'You approved this!' : 'You denied this',
                          style: TextStyle(
                              color: _acted! ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isActing ? null : _deny,
                          icon:
                              const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Deny'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side:
                                BorderSide(color: Colors.red.shade300),
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _isActing ? null : _approve,
                          icon: _isActing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : const Icon(Icons.check_rounded,
                                  size: 18),
                          label: const Text('Approve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Buddies Tab ───────────────────────────────────────────────────────────────

class BuddiesTab extends StatefulWidget {
  const BuddiesTab({super.key});

  @override
  State<BuddiesTab> createState() => _BuddiesTabState();
}

class _BuddiesTabState extends State<BuddiesTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Buddies',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: kPrimary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: kPrimary,
          indicatorWeight: 2.5,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Activity'),
            Tab(text: 'Leaderboard'),
            Tab(text: 'Manage Buddies'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _ActivitySubTab(),
          _LeaderboardSubTab(),
          _ManageBuddiesSubTab(),
        ],
      ),
    );
  }
}

// Activity sub-tab — reuses existing _ApprovalCard
class _ActivitySubTab extends StatelessWidget {
  const _ActivitySubTab();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<List<TaskSubmissionModel>>(
      stream: DatabaseService().getSubmissionsAsBuddy(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: kPrimary));
        }
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_outline_rounded,
                      size: 40, color: kPrimary),
                ),
                const SizedBox(height: 20),
                const Text('All caught up!',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 8),
                Text('No pending approvals from your friends',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 14)),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: items.length,
          separatorBuilder: (_, index) => const SizedBox(height: 16),
          itemBuilder: (context, i) =>
              _ApprovalCard(submission: items[i], buddyId: user.uid),
        );
      },
    );
  }
}

// Leaderboard sub-tab
class _LeaderboardSubTab extends StatelessWidget {
  const _LeaderboardSubTab();

  Future<List<Map<String, dynamic>>> _loadLeaderboard() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return [];

    // Get current user's data + buddy IDs
    final myDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();
    final myData = myDoc.data() ?? {};
    final buddyIds = List<String>.from(myData['buddyIds'] ?? []);

    // Include self + all buddies
    final allIds = [currentUser.uid, ...buddyIds];

    final results = <Map<String, dynamic>>[];
    for (final uid in allIds) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final userData = userDoc.data() ?? {};

      final submissionsSnap = await FirebaseFirestore.instance
          .collection('task_submissions')
          .where('userId', isEqualTo: uid)
          .where('status', isEqualTo: 'approved')
          .get();

      results.add({
        'uid': uid,
        'name': userData['displayName'] ?? 'Unknown',
        'username': userData['username'] ?? '',
        'avatarUrl': userData['photoURL'] ?? '',
        'completedTasks': submissionsSnap.docs.length,
        'isMe': uid == currentUser.uid,
      });
    }

    results.sort((a, b) =>
        (b['completedTasks'] as int).compareTo(a['completedTasks'] as int));
    return results;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadLeaderboard(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B5BAD)));
        }
        final entries = snapshot.data ?? [];
        if (entries.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B5BAD).withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.emoji_events_rounded,
                      size: 40, color: Color(0xFF2B5BAD)),
                ),
                const SizedBox(height: 20),
                const Text('No buddies yet!',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 8),
                Text('Add buddies to see the leaderboard',
                    style: TextStyle(
                        color: Colors.grey.shade500, fontSize: 14)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            final rank = i + 1;
            final isMe = e['isMe'] as bool;

            // Medal colors for top 3
            Color rankColor;
            IconData? medalIcon;
            if (rank == 1) {
              rankColor = const Color(0xFFFFD700);
              medalIcon = Icons.emoji_events_rounded;
            } else if (rank == 2) {
              rankColor = const Color(0xFFB0B8C1);
              medalIcon = Icons.emoji_events_rounded;
            } else if (rank == 3) {
              rankColor = const Color(0xFFCD7F32);
              medalIcon = Icons.emoji_events_rounded;
            } else {
              rankColor = const Color(0xFF2B5BAD).withValues(alpha: 0.5);
              medalIcon = null;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isMe
                    ? const Color(0xFF2B5BAD).withValues(alpha: 0.08)
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: isMe
                    ? Border.all(
                        color: const Color(0xFF2B5BAD).withValues(alpha: 0.4),
                        width: 1.5)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    // Rank / medal
                    SizedBox(
                      width: 36,
                      child: medalIcon != null
                          ? Icon(medalIcon, color: rankColor, size: 26)
                          : Text(
                              '#$rank',
                              style: TextStyle(
                                  color: rankColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                    ),
                    const SizedBox(width: 12),
                    // Avatar
                    CircleAvatar(
                      radius: 22,
                      backgroundColor:
                          const Color(0xFF2B5BAD).withValues(alpha: 0.12),
                      backgroundImage: (e['avatarUrl'] as String).isNotEmpty
                          ? NetworkImage(e['avatarUrl'] as String)
                          : null,
                      child: (e['avatarUrl'] as String).isEmpty
                          ? Text(
                              (e['name'] as String).isNotEmpty
                                  ? (e['name'] as String)[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: Color(0xFF2B5BAD),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    // Name + username
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                e['name'] as String,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: Color(0xFF1A1A2E)),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2B5BAD),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('You',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ],
                          ),
                          if ((e['username'] as String).isNotEmpty)
                            Text('@${e['username']}',
                                style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12)),
                        ],
                      ),
                    ),
                    // Task count
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${e['completedTasks']}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                              color: Color(0xFF2B5BAD)),
                        ),
                        Text('tasks',
                            style: TextStyle(
                                color: Colors.grey.shade500, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// Manage Buddies sub-tab — search + pending requests + buddy list
class _ManageBuddiesSubTab extends StatefulWidget {
  const _ManageBuddiesSubTab();

  @override
  State<_ManageBuddiesSubTab> createState() => _ManageBuddiesSubTabState();
}

class _ManageBuddiesSubTabState extends State<_ManageBuddiesSubTab> {
  final _controller = TextEditingController();
  dynamic _foundUser; // UserModel
  bool _isSearching = false;
  bool _isLoading = false;
  bool _requestSent = false;
  bool _alreadyPending = false;
  bool _alreadyBuddy = false;
  String? _searchError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final username = _controller.text.trim().toLowerCase();
    if (username.isEmpty) return;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final myDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();
    final myData = myDoc.data();
    if (myData?['username'] == username) {
      setState(() => _searchError = "That's your own username!");
      return;
    }

    setState(() {
      _isSearching = true;
      _foundUser = null;
      _searchError = null;
      _requestSent = false;
      _alreadyPending = false;
      _alreadyBuddy = false;
    });

    try {
      final user = await DatabaseService().findUserByUsername(username);
      if (user == null) {
        setState(() => _searchError = 'No account found with @$username');
        return;
      }
      final myBuddyIds = List<String>.from(myData?['buddyIds'] ?? []);
      if (myBuddyIds.contains(user.id)) {
        setState(() { _foundUser = user; _alreadyBuddy = true; });
        return;
      }
      final existing =
          await DatabaseService().getPendingRequest(currentUser.uid, user.id);
      setState(() { _foundUser = user; _alreadyPending = existing != null; });
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _sendRequest() async {
    if (_foundUser == null) return;
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    setState(() => _isLoading = true);
    try {
      final myDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      final myData = myDoc.data()!;
      final requestId =
          FirebaseFirestore.instance.collection('friend_requests').doc().id;
      final request = FriendRequestModel(
        id: requestId,
        fromUserId: currentUser.uid,
        fromUsername: myData['username'] as String? ?? '',
        fromName: myData['displayName'] as String? ?? '',
        toUserId: _foundUser.id,
        toUsername: _foundUser.username,
        status: FriendRequestStatus.pending,
        createdAt: DateTime.now(),
      );
      await DatabaseService().sendFriendRequest(request);
      if (mounted) setState(() => _requestSent = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeBuddy(String buddyId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    await DatabaseService().removeBuddy(currentUser.uid, buddyId);
  }

  Widget _actionButton() {
    if (_alreadyBuddy) {
      return _pill('Already a buddy', Colors.green, Icons.check);
    }
    if (_requestSent || _alreadyPending) {
      return _pill('Pending', Colors.orange, Icons.hourglass_top_rounded);
    }
    return GestureDetector(
      onTap: _isLoading ? null : _sendRequest,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
            color: kPrimary, borderRadius: BorderRadius.circular(20)),
        child: _isLoading
            ? const SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Text('Add',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
      ),
    );
  }

  Widget _pill(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          // ── Search field ──
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.grey.shade100, blurRadius: 8, spreadRadius: 2)
              ],
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Search by @username',
                    hintStyle:
                        TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    prefixText: '@ ',
                    prefixStyle: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 16),
                  ),
                ),
              ),
              GestureDetector(
                onTap: _isSearching ? null : _search,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                      color: kPrimary,
                      borderRadius: BorderRadius.circular(12)),
                  child: _isSearching
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Find',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                ),
              ),
            ]),
          ),

          if (_searchError != null) ...[
            const SizedBox(height: 10),
            Text(_searchError!,
                style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],
          if (_foundUser != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                      color: Colors.grey.shade100, blurRadius: 8, spreadRadius: 2)
                ],
              ),
              child: Row(children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: kPrimary.withValues(alpha: 0.12),
                  child: Text(
                    (_foundUser.displayName as String).isNotEmpty
                        ? (_foundUser.displayName as String)[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_foundUser.displayName as String,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF1A1A2E))),
                      Text('@${_foundUser.username}',
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 12)),
                    ],
                  ),
                ),
                _actionButton(),
              ]),
            ),
          ],

          // ── Pending Requests section ──
          const SizedBox(height: 24),
          StreamBuilder<List<FriendRequestModel>>(
            stream: DatabaseService().getIncomingRequests(currentUser.uid),
            builder: (context, reqSnap) {
              final requests = reqSnap.data ?? [];
              if (requests.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _subSectionHeader('Buddy Requests', requests.length),
                  const SizedBox(height: 10),
                  ...requests.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _RequestCard(request: r),
                      )),
                  const SizedBox(height: 14),
                ],
              );
            },
          ),

          // ── Your Buddies section ──
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .snapshots(),
            builder: (context, userSnap) {
              final data =
                  userSnap.data?.data() as Map<String, dynamic>?;
              final buddyIds =
                  List<String>.from(data?['buddyIds'] ?? []);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _subSectionHeader('Your Buddies', buddyIds.length),
                  const SizedBox(height: 10),
                  if (buddyIds.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('No buddies yet — search above to add one!',
                          style: TextStyle(
                              color: Colors.grey.shade400, fontSize: 13)),
                    )
                  else
                    FutureBuilder<List<UserModel>>(
                      future: DatabaseService().getBuddies(buddyIds),
                      builder: (context, buddySnap) {
                        if (!buddySnap.hasData) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                                child: CircularProgressIndicator(
                                    color: kPrimary, strokeWidth: 2)),
                          );
                        }
                        final buddies = buddySnap.data!;
                        return Column(
                          children: buddies.map((buddy) {
                            final initial = buddy.displayName.isNotEmpty
                                ? buddy.displayName[0].toUpperCase()
                                : '?';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.grey.shade100,
                                        blurRadius: 8,
                                        spreadRadius: 2)
                                  ],
                                ),
                                child: Row(children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor:
                                        kPrimary.withValues(alpha: 0.12),
                                    child: Text(initial,
                                        style: const TextStyle(
                                            color: kPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(buddy.displayName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Color(0xFF1A1A2E))),
                                        Text('@${buddy.username}',
                                            style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20)),
                                          title: const Text('Remove buddy?',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16)),
                                          content: Text(
                                              'Remove ${buddy.displayName} from your buddies?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('Cancel'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.red,
                                                  foregroundColor: Colors.white,
                                                  elevation: 0),
                                              child: const Text('Remove'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        await _removeBuddy(buddy.id);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.red
                                            .withValues(alpha: 0.08),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                          Icons.person_remove_rounded,
                                          color: Colors.red,
                                          size: 18),
                                    ),
                                  ),
                                ]),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _subSectionHeader(String label, int count) {
    return Row(children: [
      Text(label,
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF1A1A2E))),
      const SizedBox(width: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: kPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
        child: Text('$count',
            style: const TextStyle(
                color: kPrimary, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    ]);
  }
}

class _RequestCard extends StatefulWidget {
  final FriendRequestModel request;
  const _RequestCard({required this.request});

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _isActing = false;
  bool? _acted; // null=pending, true=accepted, false=denied

  Future<void> _accept() async {
    setState(() => _isActing = true);
    try {
      await DatabaseService().acceptFriendRequest(widget.request);
      if (mounted) setState(() => _acted = true);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _deny() async {
    setState(() => _isActing = true);
    try {
      await DatabaseService().denyFriendRequest(widget.request.id);
      if (mounted) setState(() => _acted = false);
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 8,
              spreadRadius: 2)
        ],
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: kPrimary.withValues(alpha: 0.12),
          child: Text(
            r.fromName.isNotEmpty
                ? r.fromName[0].toUpperCase()
                : '?',
            style: const TextStyle(
                color: kPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.fromName,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF1A1A2E))),
              Text('@${r.fromUsername}',
                  style: TextStyle(
                      color: Colors.grey.shade500, fontSize: 12)),
            ],
          ),
        ),
        if (_acted != null)
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: (_acted! ? Colors.green : Colors.grey)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(_acted! ? 'Accepted' : 'Denied',
                style: TextStyle(
                    color: _acted! ? Colors.green : Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          )
        else
          Row(mainAxisSize: MainAxisSize.min, children: [
            OutlinedButton(
              onPressed: _isActing ? null : _deny,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
                side: BorderSide(color: Colors.grey.shade300),
                minimumSize: const Size(60, 36),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Deny'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _isActing ? null : _accept,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size(72, 36),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: _isActing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Accept'),
            ),
          ]),
      ]),
    );
  }
}

// ── Tasks Tab ─────────────────────────────────────────────────────────────────

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('My Tasks',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<Map<DateTime, int>>(
        stream: DatabaseService().getApprovedSubmissionsByDay(user.uid),
        builder: (context, calSnap) {
          final approvedDays = calSnap.data ?? {};
          return StreamBuilder<List<TaskModel>>(
            stream: DatabaseService().getUserTasks(user.uid),
            builder: (context, taskSnap) {
              if (taskSnap.connectionState == ConnectionState.waiting &&
                  calSnap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(color: kPrimary));
              }
              final tasks = taskSnap.data ?? [];
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                      child: _buildCalendar(approvedDays)),
                  SliverToBoxAdapter(
                      child: _buildProductivityChart(approvedDays)),
                  SliverToBoxAdapter(
                      child: _buildTaskListHeader(tasks.length)),
                  if (tasks.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.task_alt,
                                size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text('No tasks yet',
                                style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey.shade400)),
                            const SizedBox(height: 8),
                            Text('Tap + to create your first task',
                                style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade400)),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _taskCard(ctx, tasks[i]),
                          childCount: tasks.length,
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCalendar(Map<DateTime, int> approvedDays) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 10,
                spreadRadius: 2)
          ],
        ),
        child: TableCalendar(
          firstDay: DateTime.utc(2024, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: _focusedDay,
          calendarFormat: CalendarFormat.month,
          startingDayOfWeek: StartingDayOfWeek.sunday,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          onPageChanged: (focusedDay) {
            setState(() => _focusedDay = focusedDay);
          },
          calendarBuilders: CalendarBuilders(
            defaultBuilder: (context, day, focusedDay) {
              final normalized =
                  DateTime(day.year, day.month, day.day);
              if (approvedDays.containsKey(normalized)) {
                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text('${day.day}',
                        style: const TextStyle(
                            color: kPrimary,
                            fontWeight: FontWeight.bold)),
                  ),
                );
              }
              return null;
            },
            markerBuilder: (context, day, events) {
              final normalized =
                  DateTime(day.year, day.month, day.day);
              final count = approvedDays[normalized] ?? 0;
              if (count == 0) return const SizedBox.shrink();
              return Positioned(
                bottom: 4,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                      color: kPrimary, shape: BoxShape.circle),
                ),
              );
            },
          ),
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF1A1A2E)),
          ),
          calendarStyle: CalendarStyle(
            selectedDecoration: const BoxDecoration(
                color: kPrimary, shape: BoxShape.circle),
            todayDecoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.25),
                shape: BoxShape.circle),
            todayTextStyle: const TextStyle(
                color: kPrimary, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildProductivityChart(Map<DateTime, int> approvedDays) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Find this week's Sunday (weekday: 1=Mon … 7=Sun; daysFromSunday = weekday%7)
    final daysFromSunday = today.weekday % 7;
    final weekStart = today.subtract(Duration(days: daysFromSunday));

    const weekLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final List<BarChartGroupData> barGroups = [];
    int maxY = 1;

    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final isFuture = day.isAfter(today);
      final count = isFuture ? 0 : (approvedDays[day] ?? 0);
      if (count > maxY) maxY = count;
      barGroups.add(BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: count.toDouble(),
            color: count > 0
                ? kPrimary
                : kPrimary.withValues(alpha: isFuture ? 0.06 : 0.15),
            width: 18,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      ));
    }

    const dayLabels = weekLabels;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 10,
                spreadRadius: 2)
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This Week',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 2),
            Text('Approved tasks per day',
                style: TextStyle(
                    fontSize: 12, color: Colors.grey.shade500)),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: BarChart(
                BarChartData(
                  maxY: (maxY + 1).toDouble(),
                  barGroups: barGroups,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) => Text(
                          dayLabels[value.toInt()],
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500),
                        ),
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                          BarTooltipItem(
                        '${rod.toY.toInt()} task${rod.toY != 1 ? 's' : ''}',
                        const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskListHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          const Text('My Tasks',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: kPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: const TextStyle(
                    color: kPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _taskCard(BuildContext context, TaskModel task) {
    final cat = _catData(task.category);
    final accent = cat['accent'] as Color;
    final bg = cat['bg'] as Color;
    final icon = cat['icon'] as IconData;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => TaskSubmissionScreen(task: task)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 8,
                spreadRadius: 2),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: [
                      _tag('+${task.screenTimeRewardMinutes}m',
                          const Color(0xFFEEFFF5),
                          const Color(0xFF2ECC71)),
                      _tag(task.targetApp, const Color(0xFFFFF0E8),
                          kPrimary),
                      if (task.category != null)
                        _tag(task.category!, bg, accent),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _tag(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(label,
          style: TextStyle(
              color: fg, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}

// ── Profile Tab ───────────────────────────────────────────────────────────────

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _logout(BuildContext context) async {
    await AuthService().signOut();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: user != null
            ? FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots()
            : const Stream.empty(),
        builder: (context, snap) {
          final data = snap.data?.data() as Map<String, dynamic>?;
          final username = data?['username'] as String? ?? '';
          // Show blank until Firestore data arrives — avoids the 'User' flash
          final displayName =
              (data?['displayName'] as String?)?.isNotEmpty == true
                  ? data!['displayName'] as String
                  : snap.hasData
                      ? (user?.displayName ?? '')
                      : '';
          return ListView(
            children: [
              const SizedBox(height: 24),
              CircleAvatar(
                radius: 50,
                backgroundColor: kPrimary.withValues(alpha: 0.15),
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                  style: const TextStyle(
                      fontSize: 40,
                      color: kPrimary,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              Text(displayName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              if (username.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('@$username',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 14,
                          color: kPrimary,
                          fontWeight: FontWeight.w600)),
                ),
              const SizedBox(height: 4),
              Text(email,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade500)),
              const SizedBox(height: 32),
              _profileTile(
                  Icons.people_rounded, 'Manage Buddies', () {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const AddBuddyScreen()));
              }),
              _profileTile(
                  Icons.apps_rounded, 'Blocked Apps', () {}),
              _profileTile(
                  Icons.notifications_rounded, 'Notifications', () {}),
              _profileTile(Icons.settings_rounded, 'Settings', () {}),
              const Divider(height: 1),
              ListTile(
                leading:
                    const Icon(Icons.logout_rounded, color: Colors.red),
                title: const Text('Logout',
                    style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500)),
                onTap: () => _logout(context),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _profileTile(
      IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: kPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: kPrimary, size: 20),
      ),
      title: Text(label,
          style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Color(0xFF1A1A2E))),
      trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
      onTap: onTap,
    );
  }
}
