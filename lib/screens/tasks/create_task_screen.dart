import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/task_model.dart';
import '../../services/database_service.dart';
import '../onboarding/first_task_screen.dart'; // kTaskCategories, kPickerIcons

const Color kPrimary = Color(0xFFF5956A);

class CreateTaskScreen extends StatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isLoading = false;
  bool _showMoreApps = false;

  String? _selectedApp;
  int _screenTimeMinutes = 15;
  String? _selectedCategory;
  final List<Map<String, dynamic>> _customCategories = [];

  // Apps pulled from user's Firestore appGoals
  Map<String, int> _userAppGoals = {};
  bool _loadingApps = true;

  static const _fallbackApps = [
    {'name': 'Instagram', 'icon': Icons.camera_alt, 'color': Color(0xFFE1306C)},
    {'name': 'TikTok', 'icon': Icons.music_note, 'color': Color(0xFF1A1A2E)},
    {'name': 'YouTube', 'icon': Icons.play_circle_fill, 'color': Color(0xFFFF0000)},
    {'name': 'Facebook', 'icon': Icons.facebook, 'color': Color(0xFF1877F2)},
    {'name': 'Netflix', 'icon': Icons.movie, 'color': Color(0xFFE50914)},
    {'name': 'Snapchat', 'icon': Icons.chat_bubble, 'color': Color(0xFFFFBF00)},
    {'name': 'Twitter / X', 'icon': Icons.tag, 'color': Color(0xFF1DA1F2)},
    {'name': 'Reddit', 'icon': Icons.forum, 'color': Color(0xFFFF4500)},
    {'name': 'Twitch', 'icon': Icons.videogame_asset, 'color': Color(0xFF9146FF)},
    {'name': 'Discord', 'icon': Icons.headset_mic, 'color': Color(0xFF5865F2)},
  ];

  @override
  void initState() {
    super.initState();
    _loadUserApps();
  }

  Future<void> _loadUserApps() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loadingApps = false);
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
      _loadingApps = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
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
              const Text('Task Category',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
              const SizedBox(height: 4),
              Text('Optional — helps organise your tasks later',
                  style:
                      TextStyle(fontSize: 13, color: Colors.grey.shade500)),
              const SizedBox(height: 18),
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
                                color: sel
                                    ? kPrimary
                                    : Colors.grey.shade600),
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
                            color: sel
                                ? kPrimary
                                : Colors.grey.shade600),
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

  // ── Create task ──────────────────────────────────────────────────────────

  Future<void> _createTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnack('Please enter a task name');
      return;
    }
    if (_selectedApp == null) {
      _showSnack('Please select an app');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final taskId =
          FirebaseFirestore.instance.collection('tasks').doc().id;

      await DatabaseService().createTask(TaskModel(
        id: taskId,
        userId: user.uid,
        title: title,
        description: _descriptionController.text.trim(),
        screenTimeRewardMinutes: _screenTimeMinutes,
        targetApp: _selectedApp!,
        createdAt: DateTime.now(),
        category: _selectedCategory,
      ));

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) _showSnack('Failed to create task');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_back, color: Color(0xFF1A1A2E)),
        ),
        title: const Text(
          'New Task',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Color(0xFF1A1A2E),
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: _loadingApps
                ? const Center(
                    child: CircularProgressIndicator(color: kPrimary))
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),

                        // Task name
                        _sectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Task Name'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _titleController,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Color(0xFF1A1A2E),
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'e.g. 10 Pushups',
                                  hintStyle: TextStyle(
                                      color: Colors.grey,
                                      fontWeight: FontWeight.normal),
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
                        _sectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Description'),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _descriptionController,
                                maxLines: 3,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF1A1A2E),
                                ),
                                decoration: const InputDecoration(
                                  hintText:
                                      'Describe what needs to be done...',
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

                        // Category
                        GestureDetector(
                          onTap: _openCategoryPicker,
                          child: _sectionCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _selectedCategory != null
                                        ? kPrimary.withValues(alpha: 0.1)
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
                                            'Tap to choose',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight:
                                              _selectedCategory != null
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                          color: _selectedCategory != null
                                              ? const Color(0xFF1A1A2E)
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

                        const SizedBox(height: 20),
                        _label('Earns time for'),
                        const SizedBox(height: 12),
                        _buildAppGrid(),

                        const SizedBox(height: 20),
                        _label('Screen Time Reward'),
                        const SizedBox(height: 12),
                        _buildScreenTimeSection(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
          ),
          _buildCreateButton(),
        ],
      ),
    );
  }

  Widget _buildAppGrid() {
    // Use user's chosen apps if loaded, otherwise show fallback list
    final appNames = _userAppGoals.isNotEmpty
        ? _userAppGoals.keys.toList()
        : (_showMoreApps
            ? _fallbackApps.map((a) => a['name'] as String).toList()
            : _fallbackApps.take(5).map((a) => a['name'] as String).toList());

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ...appNames.map((name) {
          final appData = _fallbackApps.firstWhere(
            (a) => a['name'] == name,
            orElse: () => {'icon': Icons.apps, 'color': kPrimary},
          );
          final icon = appData['icon'] as IconData;
          final selected = _selectedApp == name;
          return GestureDetector(
            onTap: () =>
                setState(() => _selectedApp = selected ? null : name),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? kPrimary.withValues(alpha: 0.1)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: selected
                    ? Border.all(color: kPrimary, width: 1.5)
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon,
                      size: 18,
                      color: selected
                          ? kPrimary
                          : Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: selected
                          ? kPrimary
                          : const Color(0xFF1A1A2E),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        // Only show MORE toggle if using fallback list
        if (_userAppGoals.isEmpty)
          GestureDetector(
            onTap: () =>
                setState(() => _showMoreApps = !_showMoreApps),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _showMoreApps ? 'LESS' : 'MORE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _showMoreApps
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildScreenTimeSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            '$_screenTimeMinutes Minutes',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: kPrimary,
            ),
          ),
          Text(
            'unlocked per completion',
            style:
                TextStyle(fontSize: 12, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: kPrimary,
              inactiveTrackColor: kPrimary.withValues(alpha: 0.15),
              thumbColor: kPrimary,
              overlayColor: kPrimary.withValues(alpha: 0.1),
              trackHeight: 4,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 10),
            ),
            child: Slider(
              value: _screenTimeMinutes.toDouble(),
              min: 5,
              max: 120,
              divisions: 23,
              onChanged: (v) =>
                  setState(() => _screenTimeMinutes = v.round()),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _timeChip('15m', 15),
              _timeChip('30m', 30),
              _timeChip('60m', 60),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeChip(String label, int minutes) {
    final selected = _screenTimeMinutes == minutes;
    return GestureDetector(
      onTap: () => setState(() => _screenTimeMinutes = minutes),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? kPrimary.withValues(alpha: 0.12)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: selected
              ? Border.all(color: kPrimary, width: 1.5)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: selected ? kPrimary : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }

  Widget _buildCreateButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: kPrimary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _createTask,
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text(
                  'Create Task',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 10,
            spreadRadius: 2,
          ),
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
        fontWeight: FontWeight.w500,
      ),
    );
  }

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
}
