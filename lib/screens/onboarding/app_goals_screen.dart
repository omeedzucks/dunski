import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'first_task_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

// ── App catalogue ─────────────────────────────────────────────────────────────

// The 6 shown by default on the goals screen
const _prominentApps = [
  {'name': 'Instagram', 'icon': Icons.camera_alt, 'color': Color(0xFFE1306C)},
  {'name': 'TikTok', 'icon': Icons.music_note, 'color': Color(0xFF1A1A2E)},
  {'name': 'YouTube', 'icon': Icons.play_circle_fill, 'color': Color(0xFFFF0000)},
  {'name': 'Facebook', 'icon': Icons.facebook, 'color': Color(0xFF1877F2)},
  {'name': 'Netflix', 'icon': Icons.movie, 'color': Color(0xFFE50914)},
  {'name': 'Snapchat', 'icon': Icons.chat_bubble, 'color': Color(0xFFFFBF00)},
];

// Additional 24 apps available via the "More" modal
const _moreApps = [
  {'name': 'Twitter / X', 'icon': Icons.tag, 'color': Color(0xFF1DA1F2)},
  {'name': 'Reddit', 'icon': Icons.forum, 'color': Color(0xFFFF4500)},
  {'name': 'Twitch', 'icon': Icons.videogame_asset, 'color': Color(0xFF9146FF)},
  {'name': 'Discord', 'icon': Icons.headset_mic, 'color': Color(0xFF5865F2)},
  {'name': 'Pinterest', 'icon': Icons.push_pin, 'color': Color(0xFFE60023)},
  {'name': 'LinkedIn', 'icon': Icons.work, 'color': Color(0xFF0077B5)},
  {'name': 'WhatsApp', 'icon': Icons.message, 'color': Color(0xFF25D366)},
  {'name': 'Telegram', 'icon': Icons.send, 'color': Color(0xFF0088CC)},
  {'name': 'Threads', 'icon': Icons.repeat, 'color': Color(0xFF1A1A2E)},
  {'name': 'BeReal', 'icon': Icons.camera, 'color': Color(0xFF1A1A2E)},
  {'name': 'Spotify', 'icon': Icons.music_video, 'color': Color(0xFF1DB954)},
  {'name': 'Hulu', 'icon': Icons.live_tv, 'color': Color(0xFF1CE783)},
  {'name': 'Disney+', 'icon': Icons.stars, 'color': Color(0xFF113CCF)},
  {'name': 'HBO Max', 'icon': Icons.video_library, 'color': Color(0xFF7100DE)},
  {'name': 'Amazon Prime', 'icon': Icons.shopping_bag, 'color': Color(0xFF00A8E0)},
  {'name': 'Apple TV+', 'icon': Icons.tv, 'color': Color(0xFF1A1A2E)},
  {'name': 'ESPN', 'icon': Icons.sports, 'color': Color(0xFFCC0000)},
  {'name': 'Peacock', 'icon': Icons.wb_sunny, 'color': Color(0xFF00A8E0)},
  {'name': 'Roblox', 'icon': Icons.games, 'color': Color(0xFFE2231A)},
  {'name': 'Minecraft', 'icon': Icons.grid_on, 'color': Color(0xFF5D7C15)},
  {'name': 'Tumblr', 'icon': Icons.post_add, 'color': Color(0xFF35465C)},
  {'name': 'Quora', 'icon': Icons.question_answer, 'color': Color(0xFFB92B27)},
  {'name': 'Bluesky', 'icon': Icons.cloud, 'color': Color(0xFF0560FF)},
  {'name': 'Steam', 'icon': Icons.gamepad, 'color': Color(0xFF1B2838)},
];

// All 30 combined for reference
const kAllApps = [..._prominentApps, ..._moreApps];

// ── Screen ───────────────────────────────────────────────────────────────────

class AppGoalsScreen extends StatefulWidget {
  const AppGoalsScreen({super.key});

  @override
  State<AppGoalsScreen> createState() => _AppGoalsScreenState();
}

class _AppGoalsScreenState extends State<AppGoalsScreen> {
  // appName -> daily minutes (only selected apps)
  final Map<String, int> _selectedApps = {};

  // Extra apps added via the "More" modal (shown in the main list)
  final Set<String> _extraShown = {};

  bool _isLoading = false;

  // Returns the list of app maps to show in the main list
  List<Map<String, Object>> get _displayedApps {
    final result = List<Map<String, Object>>.from(
      _prominentApps.map((a) => Map<String, Object>.from(a)),
    );
    for (final name in _extraShown) {
      final found = _moreApps.firstWhere(
        (a) => a['name'] == name,
        orElse: () => const {},
      );
      if (found.isNotEmpty) {
        result.add(Map<String, Object>.from(found));
      }
    }
    return result;
  }

  void _toggleApp(String name) {
    setState(() {
      if (_selectedApps.containsKey(name)) {
        _selectedApps.remove(name);
      } else {
        _selectedApps[name] = 30;
      }
    });
  }

  void _openMoreModal() {
    final searchController = TextEditingController();
    String query = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final filtered = _moreApps
              .where((a) =>
                  (a['name'] as String)
                      .toLowerCase()
                      .contains(query.toLowerCase()))
              .toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Handle
                  const SizedBox(height: 12),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'More Apps',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Toggle any app to add it to your limits',
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade500),
                        ),
                        const SizedBox(height: 14),
                        // Search
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: TextField(
                            controller: searchController,
                            onChanged: (v) => setSheet(() => query = v),
                            decoration: InputDecoration(
                              hintText: 'Search apps...',
                              hintStyle: TextStyle(
                                  color: Colors.grey.shade400, fontSize: 14),
                              prefixIcon: Icon(Icons.search,
                                  color: Colors.grey.shade400, size: 20),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final app = filtered[i];
                        final name = app['name'] as String;
                        final icon = app['icon'] as IconData;
                        final color = app['color'] as Color;
                        final selected = _selectedApps.containsKey(name);

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedApps.remove(name);
                                _extraShown.remove(name);
                              } else {
                                _selectedApps[name] = 30;
                                _extraShown.add(name);
                              }
                            });
                            setSheet(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: selected
                                  ? kPrimary.withValues(alpha: 0.05)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? kPrimary
                                    : Colors.grey.shade200,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color:
                                        color.withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                  child:
                                      Icon(icon, color: color, size: 19),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: selected
                                          ? const Color(0xFF1A1A2E)
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                                // Toggle
                                AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 200),
                                  width: 44,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? kPrimary
                                        : Colors.grey.shade300,
                                    borderRadius:
                                        BorderRadius.circular(13),
                                  ),
                                  child: AnimatedAlign(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    alignment: selected
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.all(3),
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                        elevation: 0,
                      ),
                      child: const Text('Done',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _next() async {
    if (_selectedApps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick at least one app to continue')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'appGoals': _selectedApps});
      }
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FirstTaskScreen()),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apps = _displayedApps;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stepIndicator(1),
                  const SizedBox(height: 24),
                  const Text(
                    'Which Apps Do\nYou Want to Tame?',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Toggle an app to set your daily time budget for it.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // ── App list ─────────────────────────────────────────────
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                itemCount: apps.length + 1, // +1 for the "More Apps" button
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  // Last item = "More Apps" button
                  if (i == apps.length) {
                    return _moreButton();
                  }

                  final app = apps[i];
                  final name = app['name'] as String;
                  final icon = app['icon'] as IconData;
                  final color = app['color'] as Color;
                  final selected = _selectedApps.containsKey(name);
                  final minutes = _selectedApps[name] ?? 30;

                  return GestureDetector(
                    onTap: () => _toggleApp(name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: selected
                            ? kPrimary.withValues(alpha: 0.05)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? kPrimary
                              : Colors.grey.shade200,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // App row
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color:
                                      color.withValues(alpha: 0.1),
                                  borderRadius:
                                      BorderRadius.circular(10),
                                ),
                                child:
                                    Icon(icon, color: color, size: 20),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: selected
                                      ? const Color(0xFF1A1A2E)
                                      : Colors.grey.shade600,
                                ),
                              ),
                              const Spacer(),
                              // Toggle switch
                              AnimatedContainer(
                                duration:
                                    const Duration(milliseconds: 200),
                                width: 44,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? kPrimary
                                      : Colors.grey.shade300,
                                  borderRadius:
                                      BorderRadius.circular(13),
                                ),
                                child: AnimatedAlign(
                                  duration:
                                      const Duration(milliseconds: 200),
                                  alignment: selected
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    margin: const EdgeInsets.all(3),
                                    width: 20,
                                    height: 20,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Slider shown inline when selected
                          if (selected) ...[
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Daily budget',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                                Text(
                                  '$minutes min / day',
                                  style: const TextStyle(
                                    color: kPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: kPrimary,
                                inactiveTrackColor:
                                    kPrimary.withValues(alpha: 0.15),
                                thumbColor: kPrimary,
                                overlayColor:
                                    kPrimary.withValues(alpha: 0.1),
                                trackHeight: 3,
                                thumbShape:
                                    const RoundSliderThumbShape(
                                        enabledThumbRadius: 8),
                              ),
                              child: Slider(
                                value: minutes.toDouble(),
                                min: 5,
                                max: 180,
                                divisions: 35,
                                onChanged: (v) => setState(() =>
                                    _selectedApps[name] = v.round()),
                              ),
                            ),
                            // Quick-pick buttons
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceEvenly,
                              children: [15, 30, 60, 90].map((m) {
                                final active = minutes == m;
                                return GestureDetector(
                                  onTap: () => setState(
                                      () => _selectedApps[name] = m),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? kPrimary.withValues(
                                              alpha: 0.12)
                                          : Colors.grey.shade100,
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      border: active
                                          ? Border.all(
                                              color: kPrimary, width: 1.2)
                                          : null,
                                    ),
                                    child: Text(
                                      '${m}m',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: active
                                            ? kPrimary
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Bottom button ────────────────────────────────────────
            Padding(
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
                      : Text(
                          _selectedApps.isEmpty
                              ? 'Select at least one app'
                              : 'Next → (${_selectedApps.length} selected)',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moreButton() {
    return GestureDetector(
      onTap: _openMoreModal,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline,
                color: Colors.grey.shade500, size: 18),
            const SizedBox(width: 8),
            Text(
              'More Apps  (24 more available)',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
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
}
