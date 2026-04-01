import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/task_model.dart';
import '../../models/task_submission_model.dart';
import '../../models/user_model.dart';
import '../../services/storage_service.dart';
import '../../services/database_service.dart';
import '../../services/ml_service.dart';
import '../../services/pose_service.dart';
import 'live_scan_screen.dart';
import 'pose_detection_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

class TaskSubmissionScreen extends StatefulWidget {
  final TaskModel task;
  const TaskSubmissionScreen({super.key, required this.task});

  @override
  State<TaskSubmissionScreen> createState() => _TaskSubmissionScreenState();
}

class _TaskSubmissionScreenState extends State<TaskSubmissionScreen> {
  final _picker = ImagePicker();
  File? _photo;
  List<UserModel> _buddies = [];
  Set<String> _selectedBuddyIds = {};
  bool _isSubmitting = false;
  bool _loadingBuddies = true;
  bool _isSolo = false;

  // ML verification
  List<String> _mlLabels = [];
  bool _mlVerified = false;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _loadBuddies();
  }

  Future<void> _loadBuddies() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loadingBuddies = false);
      return;
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data() ?? {};
    final buddyIds = List<String>.from(data['buddyIds'] ?? []);
    _isSolo = data['isSolo'] ?? false;

    if (buddyIds.isEmpty) {
      setState(() => _loadingBuddies = false);
      return;
    }

    final buddies = await DatabaseService().getBuddies(buddyIds);
    setState(() {
      _buddies = buddies;
      _selectedBuddyIds = {for (final b in buddies) b.id};
      _loadingBuddies = false;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
      if (picked != null) {
        final file = File(picked.path);
        setState(() {
          _photo = file;
          _mlLabels = [];
          _mlVerified = false;
        });
        _analyzePhoto(file); // run ML in background
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
              'Could not access ${source == ImageSource.camera ? 'camera' : 'photos'}: $e')),
        );
      }
    }
  }

  bool get _isExerciseTask {
    final cat = widget.task.category?.toLowerCase() ?? '';
    if (cat == 'exercise') return true;
    final t = widget.task.title.toLowerCase();
    return t.contains('pushup') ||
        t.contains('push-up') ||
        t.contains('push up') ||
        t.contains('squat') ||
        t.contains('situp') ||
        t.contains('sit-up') ||
        t.contains('crunch') ||
        t.contains('jumping jack') ||
        t.contains('plank') ||
        t.contains('workout') ||
        t.contains('gym') ||
        t.contains('exercise');
  }

  Future<void> _openLiveScan() async {
    if (_isExerciseTask) {
      // PoseDetectionScreen pops with true when reps are done.
      // It never calls takePicture on the streaming controller — no crash.
      final bool? repsComplete = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => PoseDetectionScreen(task: widget.task)),
      );
      if (repsComplete == true && mounted) {
        final info =
            PoseService.resolveExercise(widget.task.title, widget.task.category);
        setState(() {
          _mlVerified = true;
          _mlLabels = [info.name, 'Rep counted ✓'];
        });
        // Show a quick dialog so the user knows what's happening,
        // then open a clean camera session for the proof photo.
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded,
                    color: Colors.green, size: 64),
                SizedBox(height: 12),
                Text('Reps complete!',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 20)),
                SizedBox(height: 6),
                Text('Now take a quick proof photo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey)),
              ],
            ),
            actions: [
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Take Photo',
                      style: TextStyle(
                          color: kPrimary, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
        if (mounted) await _pickImage(ImageSource.camera);
      }
    } else {
      final File? result = await Navigator.push<File>(
        context,
        MaterialPageRoute(
            builder: (_) => LiveScanScreen(task: widget.task)),
      );
      if (result != null && mounted) {
        setState(() {
          _photo = result;
          _mlLabels = [];
          _mlVerified = false;
        });
        _analyzePhoto(result);
      }
    }
  }

  Future<void> _analyzePhoto(File photo) async {
    setState(() => _isScanning = true);
    try {
      final result = await MlService.analyzePhoto(
        photo,
        taskTitle: widget.task.title,
        taskCategory: widget.task.category,
      );
      if (mounted) {
        setState(() {
          _mlLabels = result.labels;
          _mlVerified = result.autoVerified;
        });
      }
    } catch (_) {
      // ML failure is non-fatal — submission still works normally
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _submit() async {
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Take or pick a photo first!')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Load submitter info for denormalization
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final submitterName = userDoc.data()?['displayName'] ?? 'User';
      final submitterUsername = userDoc.data()?['username'] ?? '';

      final buddyIdsToSend = _selectedBuddyIds.toList();

      // Upload photo to Firebase Storage
      final photoUrl = await StorageService()
          .uploadTaskPhoto(user.uid, widget.task.id, _photo!);

      // Create submission in Firestore
      final submissionId = FirebaseFirestore.instance
          .collection('task_submissions')
          .doc()
          .id;

      // AI-verified submissions skip buddy approval
      final isSoloSubmission =
          buddyIdsToSend.isEmpty || _isSolo || _mlVerified;

      await DatabaseService().createTaskSubmission(TaskSubmissionModel(
        id: submissionId,
        taskId: widget.task.id,
        userId: user.uid,
        photoUrl: photoUrl,
        buddyIds: _mlVerified ? [] : buddyIdsToSend,
        submittedAt: DateTime.now(),
        status: isSoloSubmission
            ? SubmissionStatus.approved
            : SubmissionStatus.pending,
        isNotified: isSoloSubmission,
        screenTimeReward: widget.task.screenTimeRewardMinutes,
        taskTitle: widget.task.title,
        taskTargetApp: widget.task.targetApp,
        submitterName: submitterName,
        submitterUsername: submitterUsername,
        mlLabels: _mlLabels,
        mlAutoVerified: _mlVerified,
      ));

      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24)),
            contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isSoloSubmission
                        ? Colors.green.withValues(alpha: 0.1)
                        : kPrimary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSoloSubmission
                        ? Icons.check_circle_rounded
                        : Icons.send_rounded,
                    color: isSoloSubmission ? Colors.green : kPrimary,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isSoloSubmission ? 'Task Complete!' : 'Proof Sent!',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  _mlVerified
                      ? 'AI verified your photo!'
                      : isSoloSubmission
                          ? '"${widget.task.title}" is done!'
                          : 'Waiting for your buddy to approve',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSoloSubmission
                        ? Colors.green.withValues(alpha: 0.08)
                        : kPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '+${widget.task.screenTimeRewardMinutes} min of ${widget.task.targetApp} ${isSoloSubmission ? 'unlocked!' : 'on approval'}',
                    style: TextStyle(
                      color: isSoloSubmission ? Colors.green : kPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
            actions: [
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    isSoloSubmission ? 'Awesome!' : 'Got it!',
                    style: TextStyle(
                        color: isSoloSubmission ? Colors.green : kPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        );
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Icon(Icons.chevron_left,
                color: Color(0xFF1A1A2E), size: 22),
          ),
        ),
        title: const Text('Show Your Proof',
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF1A1A2E))),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),

                  // Task summary card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF5C52D5), Color(0xFF8B7FF5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Earns time for ${task.targetApp}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.bolt_rounded,
                                  color: Colors.white, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '+${task.screenTimeRewardMinutes}m',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Photo area
                  const Text('Your Proof Photo',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E))),
                  const SizedBox(height: 4),
                  Text(
                    'Take a clear photo showing you completed the task',
                    style: TextStyle(
                        fontSize: 13, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 14),

                  // Photo box
                  GestureDetector(
                    onTap: () => _showImageSourceSheet(),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      height: 220,
                      decoration: BoxDecoration(
                        color: _photo != null
                            ? Colors.transparent
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _photo != null
                              ? kPrimary
                              : Colors.grey.shade200,
                          width: _photo != null ? 2 : 1,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: _photo != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(_photo!, fit: BoxFit.cover),
                                  // Scanning overlay
                                  if (_isScanning)
                                    Container(
                                      color:
                                          Colors.black.withValues(alpha: 0.45),
                                      child: const Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5),
                                          SizedBox(height: 12),
                                          Text('AI scanning...',
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 14)),
                                        ],
                                      ),
                                    ),
                                  // AI verified badge
                                  if (_mlVerified && !_isScanning)
                                    Positioned(
                                      bottom: 10,
                                      left: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade600,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.verified_rounded,
                                                color: Colors.white, size: 14),
                                            SizedBox(width: 4),
                                            Text('AI Verified',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  // Edit button
                                  if (!_isScanning)
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: GestureDetector(
                                        onTap: _showImageSourceSheet,
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.5),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                              Icons.edit_rounded,
                                              color: Colors.white,
                                              size: 18),
                                        ),
                                      ),
                                    ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      color:
                                          kPrimary.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                        Icons.camera_alt_rounded,
                                        color: kPrimary,
                                        size: 28),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text('Tap to add your proof photo',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: Color(0xFF1A1A2E))),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Camera or photo library',
                                    style: TextStyle(
                                        color: Colors.grey.shade400,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                  // Quick action buttons if no photo yet
                  if (_photo == null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _photoBtn(
                            icon: Icons.camera_alt_rounded,
                            label: 'Take Photo',
                            onTap: () => _pickImage(ImageSource.camera),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _photoBtn(
                            icon: Icons.photo_library_rounded,
                            label: 'Choose Photo',
                            onTap: () => _pickImage(ImageSource.gallery),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _photoBtn(
                            icon: Icons.psychology_rounded,
                            label: 'Live AI',
                            onTap: _openLiveScan,
                            accent: true,
                          ),
                        ),
                      ],
                    ),
                  ],

                  // ML labels section
                  if (_mlLabels.isNotEmpty && !_isScanning) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.psychology_rounded,
                            color: _mlVerified
                                ? Colors.green.shade600
                                : Colors.grey.shade500,
                            size: 15),
                        const SizedBox(width: 5),
                        Text(
                          _mlVerified
                              ? 'AI detected — auto-approved!'
                              : 'AI detected in photo:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _mlVerified
                                ? Colors.green.shade600
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _mlLabels.take(6).map((label) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _mlVerified
                                ? Colors.green.withValues(alpha: 0.08)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _mlVerified
                                  ? Colors.green.withValues(alpha: 0.3)
                                  : Colors.grey.shade200,
                            ),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: _mlVerified
                                  ? Colors.green.shade700
                                  : Colors.grey.shade700,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Buddy selection
                  if (_loadingBuddies)
                    const Center(
                        child: CircularProgressIndicator(
                            color: kPrimary))
                  else if (_buddies.isEmpty)
                    _soloModeCard()
                  else
                    _buddySelector(),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),

          // Submit button
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: _photo != null
                    ? [
                        BoxShadow(
                          color: kPrimary.withValues(alpha: 0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : [],
              ),
              child: ElevatedButton(
                onPressed: (_photo == null || _isSubmitting || _isScanning)
                    ? null
                    : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade200,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(
                        _mlVerified
                            ? 'Submit — AI Verified ✓'
                            : (_buddies.isEmpty || _isSolo)
                                ? 'Complete Task ✓'
                                : 'Send to Buddy for Approval',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            _sheetOption(
              icon: Icons.camera_alt_rounded,
              label: 'Take a Photo',
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 12),
            _sheetOption(
              icon: Icons.photo_library_rounded,
              label: 'Choose from Library',
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 12),
            _sheetOption(
              icon: Icons.psychology_rounded,
              label: 'Live AI Scan',
              subtitle: _isExerciseTask ? 'Counts your reps automatically' : 'AI detects and verifies your task',
              onTap: () {
                Navigator.of(ctx).pop();
                _openLiveScan();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: kPrimary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Color(0xFF1A1A2E))),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade500)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool accent = false,
  }) {
    final color = accent ? const Color(0xFFF5956A) : kPrimary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: accent
              ? kPrimary.withValues(alpha: 0.13)
              : kPrimary.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: accent
                ? kPrimary.withValues(alpha: 0.45)
                : kPrimary.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _soloModeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.person_rounded,
                color: Colors.green, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Solo Mode',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF1A1A2E))),
                SizedBox(height: 2),
                Text(
                  'Your task will be auto-approved. Add a buddy for accountability!',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buddySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Send to',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E))),
        const SizedBox(height: 4),
        Text(
          'Select which buddies should approve this',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 12),
        ..._buddies.map((buddy) {
          final selected = _selectedBuddyIds.contains(buddy.id);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (selected) {
                  _selectedBuddyIds.remove(buddy.id);
                } else {
                  _selectedBuddyIds.add(buddy.id);
                }
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: selected
                    ? kPrimary.withValues(alpha: 0.06)
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? kPrimary : Colors.grey.shade200,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        kPrimary.withValues(alpha: 0.12),
                    child: Text(
                      buddy.displayName.isNotEmpty
                          ? buddy.displayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          color: kPrimary,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(buddy.displayName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Color(0xFF1A1A2E))),
                        Text('@${buddy.username}',
                            style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 12)),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color:
                          selected ? kPrimary : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? kPrimary
                            : Colors.grey.shade400,
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check,
                            color: Colors.white, size: 14)
                        : null,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
