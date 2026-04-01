import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/task_model.dart';
import '../../services/database_service.dart';
import '../onboarding/app_goals_screen.dart'; // for kAllApps
import 'add_buddy_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

// ── Task categories ───────────────────────────────────────────────────────────

const kTaskCategories = [
  {'name': 'Exercise', 'icon': Icons.fitness_center, 'color': Color(0xFF4CAF50)},
  {'name': 'School', 'icon': Icons.school, 'color': Color(0xFF2196F3)},
  {'name': 'Work', 'icon': Icons.work_outline, 'color': Color(0xFF9C27B0)},
  {'name': 'Reading', 'icon': Icons.menu_book, 'color': Color(0xFFFF9800)},
  {'name': 'Chores', 'icon': Icons.cleaning_services, 'color': Color(0xFF795548)},
  {'name': 'Meditation', 'icon': Icons.self_improvement, 'color': Color(0xFF00BCD4)},
  {'name': 'Creative', 'icon': Icons.palette, 'color': Color(0xFFFF5722)},
  {'name': 'Health', 'icon': Icons.favorite, 'color': Color(0xFFF44336)},
  {'name': 'Finance', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF607D8B)},
  {'name': 'Social', 'icon': Icons.people, 'color': Color(0xFFE91E63)},
];

// Icons available for custom categories
const kPickerIcons = [
  Icons.star, Icons.bolt, Icons.flag, Icons.music_note,
  Icons.directions_run, Icons.psychology, Icons.science,
  Icons.sports_basketball, Icons.sports_soccer, Icons.sports_esports,
  Icons.restaurant, Icons.local_cafe, Icons.nature, Icons.pets,
  Icons.code, Icons.brush, Icons.camera_alt, Icons.travel_explore,
  Icons.home_work, Icons.volunteer_activism,
];

// ── Screen ───────────────────────────────────────────────────────────────────

class FirstTaskScreen extends StatefulWidget {
  const FirstTaskScreen({super.key});

  @override
  State<FirstTaskScreen> createState() => _FirstTaskScreenState();
}

class _FirstTaskScreenState extends State<FirstTaskScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  bool _isLoading = false;
  bool _isFetchingApps = true;
  String? _selectedApp;
  int _rewardMinutes = 15;

  // Category state
  String? _selectedCategory; // null = no category chosen
  // For custom categories the user creates
  final List<Map<String, dynamic>> _customCategories = [];

  // Loaded from the user's appGoals in Firestore
  Map<String, int> _userAppGoals = {};

  @override
  void initState() {
    super.initState();
    _loadUserApps();
  }

  Future<void> _loadUserApps() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isFetchingApps = false);
      return;
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final raw = doc.data()?['appGoals'];
    final Map<String, int> goals = {};
    if (raw is Map) {
      raw.forEach((k, v) => goals[k.toString()] = (v as num).toInt());
    }
    setState(() {
      _userAppGoals = goals;
      _isFetchingApps = false;
    });
  }

  // ── Category picker ──────────────────────────────────────────────────────

  void _openCategoryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 32),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Task Category',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E)),
              ),
              const SizedBox(height: 4),
              Text('Optional — helps organise your tasks later',
                  style:
                      TextStyle(fontSize: 13, color: Colors.grey.shade500)),
              const SizedBox(height: 18),
              // Preset categories
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ...kTaskCategories.map((cat) {
                    final name = cat['name'] as String;
                    final icon = cat['icon'] as IconData;
                    final color = cat['color'] as Color;
                    final sel = _selectedCategory == name;
                    return GestureDetector(
                      onTap: () {
                        setState(() =>
                            _selectedCategory = sel ? null : name);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: sel
                              ? color.withValues(alpha: 0.1)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: sel
                              ? Border.all(color: color, width: 1.5)
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon,
                                size: 16,
                                color: sel ? color : Colors.grey.shade600),
                            const SizedBox(width: 6),
                            Text(name,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: sel
                                        ? color
                                        : const Color(0xFF1A1A2E))),
                          ],
                        ),
                      ),
                    );
                  }),
                  // Custom categories the user created
                  ..._customCategories.map((cat) {
                    final name = cat['name'] as String;
                    final icon = cat['icon'] as IconData;
                    final sel = _selectedCategory == name;
                    return GestureDetector(
                      onTap: () {
                        setState(() =>
                            _selectedCategory = sel ? null : name);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: sel
                              ? kPrimary.withValues(alpha: 0.1)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: sel
                              ? Border.all(color: kPrimary, width: 1.5)
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon,
                                size: 16,
                                color:
                                    sel ? kPrimary : Colors.grey.shade600),
                            const SizedBox(width: 6),
                            Text(name,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: sel
                                        ? kPrimary
                                        : const Color(0xFF1A1A2E))),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),
              // Create custom category
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openCustomCategoryCreator();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: kPrimary.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add, color: kPrimary, size: 18),
                      SizedBox(width: 8),
                      Text('Create custom category',
                          style: TextStyle(
                              color: kPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCustomCategoryCreator() {
    final nameCtrl = TextEditingController();
    IconData? pickedIcon;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Create Category',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 16),
                // Name field
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: TextField(
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Category name...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Pick an icon',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                // Icon grid
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: kPickerIcons.map((ico) {
                    final sel = pickedIcon == ico;
                    return GestureDetector(
                      onTap: () => setSheet(() => pickedIcon = ico),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: sel
                              ? kPrimary.withValues(alpha: 0.1)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: sel
                              ? Border.all(color: kPrimary, width: 1.5)
                              : null,
                        ),
                        child: Icon(ico,
                            size: 22,
                            color: sel ? kPrimary : Colors.grey.shade600),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty || pickedIcon == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Enter a name and pick an icon')),
                      );
                      return;
                    }
                    setState(() {
                      _customCategories
                          .add({'name': name, 'icon': pickedIcon});
                      _selectedCategory = name;
                    });
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    elevation: 0,
                  ),
                  child: const Text('Save Category',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Add-app dialog ───────────────────────────────────────────────────────

  void _openAddAppDialog() {
    // Apps not yet in user's goals
    final available = kAllApps
        .where((a) => !_userAppGoals.containsKey(a['name'] as String))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("You've already added all available apps!")),
      );
      return;
    }

    String? pickedApp;
    int pickedMinutes = 30;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 32),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Add an App',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 6),
              Text('Choose an app and set its daily time budget',
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade500)),
              const SizedBox(height: 20),
              // App grid
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: available.map((app) {
                  final name = app['name'] as String;
                  final icon = app['icon'] as IconData;
                  final color = app['color'] as Color;
                  final sel = pickedApp == name;
                  return GestureDetector(
                    onTap: () =>
                        setSheetState(() => pickedApp = name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: sel
                            ? kPrimary.withValues(alpha: 0.08)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: sel
                            ? Border.all(color: kPrimary, width: 1.5)
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon,
                              size: 17,
                              color: sel ? kPrimary : color),
                          const SizedBox(width: 6),
                          Text(name,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: sel
                                      ? kPrimary
                                      : const Color(0xFF1A1A2E))),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              // Time slider (shown once an app is picked)
              if (pickedApp != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Daily budget',
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w500)),
                    Text('$pickedMinutes min / day',
                        style: const TextStyle(
                            color: kPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: kPrimary,
                    inactiveTrackColor:
                        kPrimary.withValues(alpha: 0.15),
                    thumbColor: kPrimary,
                    overlayColor: kPrimary.withValues(alpha: 0.1),
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 8),
                  ),
                  child: Slider(
                    value: pickedMinutes.toDouble(),
                    min: 5,
                    max: 180,
                    divisions: 35,
                    onChanged: (v) =>
                        setSheetState(() => pickedMinutes = v.round()),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [15, 30, 60, 90].map((m) {
                    final active = pickedMinutes == m;
                    return GestureDetector(
                      onTap: () =>
                          setSheetState(() => pickedMinutes = m),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? kPrimary.withValues(alpha: 0.1)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                          border: active
                              ? Border.all(
                                  color: kPrimary, width: 1.2)
                              : null,
                        ),
                        child: Text('${m}m',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? kPrimary
                                    : Colors.grey.shade600)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
              // Add button
              ElevatedButton(
                onPressed: pickedApp == null
                    ? null
                    : () async {
                        final name = pickedApp!;
                        final minutes = pickedMinutes;
                        Navigator.of(ctx).pop(); // close sheet first
                        try {
                          final user =
                              FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .update({'appGoals.$name': minutes});
                          }
                          if (mounted) {
                            setState(() {
                              _userAppGoals[name] = minutes;
                            });
                          }
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Failed to add app')),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade200,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                ),
                child: Text(
                  pickedApp == null ? 'Select an app first' : 'Add App',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Reward confirmation popup ────────────────────────────────────────────

  Future<bool> _showRewardConfirmation() async {
    final app = _selectedApp ?? 'your app';
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: kPrimary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: kPrimary, size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Confirm Your Reward',
                style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E)),
              ),
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      height: 1.6),
                  children: [
                    const TextSpan(
                        text:
                            'Every time you complete this task, you unlock '),
                    TextSpan(
                      text: '$_rewardMinutes minutes',
                      style: const TextStyle(
                          color: kPrimary, fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: ' of $app time.\n\n'),
                    const TextSpan(
                        text:
                            'Your buddy needs to approve your photo proof first.'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Text('Edit',
                          style:
                              TextStyle(color: Colors.grey.shade600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                        elevation: 0,
                      ),
                      child: const Text("Looks good!"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result == true;
  }

  // ── Save & navigate ──────────────────────────────────────────────────────

  Future<void> _next() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Give your task a name')),
      );
      return;
    }
    if (_selectedApp == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Pick which app this task earns time for')),
      );
      return;
    }

    // Show confirmation popup
    final confirmed = await _showRewardConfirmation();
    if (!confirmed || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final taskId =
            FirebaseFirestore.instance.collection('tasks').doc().id;
        await DatabaseService().createTask(TaskModel(
          id: taskId,
          userId: user.uid,
          title: title,
          description: _descController.text.trim(),
          screenTimeRewardMinutes: _rewardMinutes,
          targetApp: _selectedApp!,
          createdAt: DateTime.now(),
          category: _selectedCategory,
        ));
      }
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddBuddyScreen()),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _isFetchingApps
                  ? const Center(
                      child: CircularProgressIndicator(color: kPrimary))
                  : SingleChildScrollView(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),
                          _stepIndicator(2),
                          const SizedBox(height: 32),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Create Your\nFirst Task',
                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A1A2E),
                                  height: 1.2,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const AddBuddyScreen()),
                                ),
                                child: Text(
                                  'Skip',
                                  style: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'What will you do to earn screen time?',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                                height: 1.6),
                          ),
                          const SizedBox(height: 28),

                          // Task name
                          _card(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                _label('Task Name'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _titleController,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. Do 20 push-ups',
                                    hintStyle: TextStyle(
                                        color: Colors.grey,
                                        fontWeight:
                                            FontWeight.normal),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Description
                          _card(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                _label('Description (optional)'),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _descController,
                                  maxLines: 2,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF1A1A2E)),
                                  decoration: const InputDecoration(
                                    hintText: 'Add more details...',
                                    hintStyle:
                                        TextStyle(color: Colors.grey),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Category picker
                          GestureDetector(
                            onTap: _openCategoryPicker,
                            child: _card(
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: _selectedCategory != null
                                          ? kPrimary.withValues(
                                              alpha: 0.1)
                                          : Colors.grey.shade100,
                                      borderRadius:
                                          BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      _selectedCategory != null
                                          ? _categoryIcon(
                                              _selectedCategory!)
                                          : Icons.category_outlined,
                                      color: _selectedCategory != null
                                          ? kPrimary
                                          : Colors.grey.shade400,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _label('Category (optional)'),
                                        const SizedBox(height: 2),
                                        Text(
                                          _selectedCategory ??
                                              'Tap to choose a category',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight:
                                                _selectedCategory != null
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                            color:
                                                _selectedCategory != null
                                                    ? const Color(
                                                        0xFF1A1A2E)
                                                    : Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    _selectedCategory != null
                                        ? Icons.check_circle_rounded
                                        : Icons.chevron_right,
                                    color: _selectedCategory != null
                                        ? kPrimary
                                        : Colors.grey.shade400,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // App selection
                          Row(
                            children: [
                              _label('Earns time for...'),
                              const Spacer(),
                              GestureDetector(
                                onTap: _openAddAppDialog,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: kPrimary.withValues(
                                        alpha: 0.08),
                                    borderRadius:
                                        BorderRadius.circular(20),
                                    border: Border.all(
                                        color: kPrimary.withValues(
                                            alpha: 0.3)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add,
                                          size: 14, color: kPrimary),
                                      SizedBox(width: 4),
                                      Text('Add app',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: kPrimary,
                                            fontWeight: FontWeight.bold,
                                          )),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_userAppGoals.isEmpty)
                            Text(
                              'No apps selected yet — tap + Add app',
                              style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 13),
                            )
                          else
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children:
                                  _userAppGoals.keys.map((name) {
                                final selected = _selectedApp == name;
                                final appData = kAllApps.firstWhere(
                                  (a) => a['name'] == name,
                                  orElse: () => {
                                    'icon': Icons.apps,
                                    'color': kPrimary,
                                  },
                                );
                                final icon =
                                    appData['icon'] as IconData;
                                final color =
                                    appData['color'] as Color;
                                return GestureDetector(
                                  onTap: () => setState(() =>
                                      _selectedApp =
                                          selected ? null : name),
                                  child: AnimatedContainer(
                                    duration: const Duration(
                                        milliseconds: 200),
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? kPrimary.withValues(
                                              alpha: 0.08)
                                          : Colors.grey.shade100,
                                      borderRadius:
                                          BorderRadius.circular(14),
                                      border: selected
                                          ? Border.all(
                                              color: kPrimary,
                                              width: 1.5)
                                          : null,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(icon,
                                            size: 18,
                                            color: selected
                                                ? kPrimary
                                                : color),
                                        const SizedBox(width: 6),
                                        Text(
                                          name,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight:
                                                FontWeight.w600,
                                            color: selected
                                                ? kPrimary
                                                : const Color(
                                                    0xFF1A1A2E),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),

                          const SizedBox(height: 24),

                          // Reward time
                          _label('Screen Time Reward'),
                          const SizedBox(height: 12),
                          _card(
                            child: Column(
                              children: [
                                Text(
                                  '$_rewardMinutes Minutes',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: kPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'unlocked per task completion',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade400),
                                ),
                                const SizedBox(height: 8),
                                SliderTheme(
                                  data: SliderTheme.of(context)
                                      .copyWith(
                                    activeTrackColor: kPrimary,
                                    inactiveTrackColor: kPrimary
                                        .withValues(alpha: 0.15),
                                    thumbColor: kPrimary,
                                    overlayColor: kPrimary
                                        .withValues(alpha: 0.1),
                                    trackHeight: 4,
                                    thumbShape:
                                        const RoundSliderThumbShape(
                                            enabledThumbRadius: 9),
                                  ),
                                  child: Slider(
                                    value: _rewardMinutes.toDouble(),
                                    min: 5,
                                    max: 120,
                                    divisions: 23,
                                    onChanged: (v) => setState(() =>
                                        _rewardMinutes = v.round()),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children:
                                      [10, 15, 30, 60].map((m) {
                                    final sel = _rewardMinutes == m;
                                    return GestureDetector(
                                      onTap: () => setState(
                                          () => _rewardMinutes = m),
                                      child: Container(
                                        padding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 8),
                                        decoration: BoxDecoration(
                                          color: sel
                                              ? kPrimary.withValues(
                                                  alpha: 0.1)
                                              : Colors.grey.shade100,
                                          borderRadius:
                                              BorderRadius.circular(
                                                  20),
                                          border: sel
                                              ? Border.all(
                                                  color: kPrimary,
                                                  width: 1.5)
                                              : null,
                                        ),
                                        child: Text('${m}m',
                                            style: TextStyle(
                                                fontWeight:
                                                    FontWeight.w600,
                                                fontSize: 13,
                                                color: sel
                                                    ? kPrimary
                                                    : Colors
                                                        .grey.shade600)),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
            ),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  IconData _categoryIcon(String name) {
    final preset = kTaskCategories.firstWhere(
      (c) => c['name'] == name,
      orElse: () => const {},
    );
    if (preset.isNotEmpty) return preset['icon'] as IconData;
    final custom = _customCategories.firstWhere(
      (c) => c['name'] == name,
      orElse: () => const {},
    );
    return custom.isNotEmpty
        ? custom['icon'] as IconData
        : Icons.category;
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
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
      child: child,
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: TextStyle(
          fontSize: 13,
          color: Colors.grey.shade500,
          fontWeight: FontWeight.w500),
    );
  }

  Widget _stepIndicator(int current) {
    return Row(
      children: List.generate(3, (i) {
        final active = i == current - 1;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(right: 6),
          width: active ? 28 : 10,
          height: 10,
          decoration: BoxDecoration(
            color: active ? kPrimary : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(5),
          ),
        );
      }),
    );
  }

  Widget _bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: kPrimary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _next,
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30)),
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Text('Next →',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
