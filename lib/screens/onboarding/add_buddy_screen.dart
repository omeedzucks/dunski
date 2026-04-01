import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../models/friend_request_model.dart';
import '../../services/database_service.dart';
import '../home/home_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

class AddBuddyScreen extends StatefulWidget {
  const AddBuddyScreen({super.key});

  @override
  State<AddBuddyScreen> createState() => _AddBuddyScreenState();
}

class _AddBuddyScreenState extends State<AddBuddyScreen> {
  final _usernameController = TextEditingController();
  UserModel? _foundUser;
  bool _isSearching = false;
  bool _isLoading = false;
  bool _added = false;
  String? _searchError;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _searchBuddy() async {
    final username = _usernameController.text.trim().toLowerCase();
    if (username.isEmpty) return;

    // Check if it's the current user's own username
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      final myUsername = doc.data()?['username'] ?? '';
      if (username == myUsername) {
        setState(() {
          _searchError = "That's your own username!";
          _foundUser = null;
        });
        return;
      }
    }

    setState(() {
      _isSearching = true;
      _foundUser = null;
      _searchError = null;
      _added = false;
    });

    try {
      final user =
          await DatabaseService().findUserByUsername(username);
      setState(() {
        _foundUser = user;
        if (user == null) {
          _searchError = 'No account found with @$username';
        }
      });
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _addBuddy() async {
    if (_foundUser == null) return;
    setState(() => _isLoading = true);
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        final myDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();
        final myData = myDoc.data()!;
        final requestId = FirebaseFirestore.instance
            .collection('friend_requests')
            .doc()
            .id;
        final request = FriendRequestModel(
          id: requestId,
          fromUserId: currentUser.uid,
          fromUsername: myData['username'] as String? ?? '',
          fromName: myData['displayName'] as String? ?? '',
          toUserId: _foundUser!.id,
          toUsername: _foundUser!.username,
          status: FriendRequestStatus.pending,
          createdAt: DateTime.now(),
        );
        await DatabaseService().sendFriendRequest(request);
        setState(() => _added = true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _finish({bool solo = false}) async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && solo) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'isSolo': true});
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    _stepIndicator(3),
                    const SizedBox(height: 32),
                    const Text(
                      'Add Your\nAccountability Buddy',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Your buddy approves your task photos and keeps you honest. Search by their @username — they\'ll need to accept before you can send approvals.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade500,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Search field
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade100,
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _usernameController,
                              keyboardType: TextInputType.text,
                              onSubmitted: (_) => _searchBuddy(),
                              decoration: InputDecoration(
                                hintText: 'Search by @username',
                                hintStyle: TextStyle(
                                    color: Colors.grey.shade400,
                                    fontSize: 14),
                                prefixText: '@ ',
                                prefixStyle: const TextStyle(
                                    color: kPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15),
                                border: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 18, vertical: 16),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _searchBuddy,
                            child: Container(
                              margin: const EdgeInsets.all(8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: kPrimary,
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                              child: _isSearching
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    )
                                  : const Text('Find',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Error
                    if (_searchError != null) ...[
                      const SizedBox(height: 12),
                      Text(_searchError!,
                          style: const TextStyle(
                              color: Colors.red, fontSize: 13)),
                    ],

                    // Found user card
                    if (_foundUser != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.shade100,
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor:
                                  kPrimary.withValues(alpha: 0.12),
                              child: Text(
                                _foundUser!.displayName.isNotEmpty
                                    ? _foundUser!.displayName[0]
                                        .toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: kPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(_foundUser!.displayName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: Color(0xFF1A1A2E))),
                                  Text(
                                    '@${_foundUser!.username}',
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            _added
                                ? Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.green
                                          .withValues(alpha: 0.1),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize:
                                          MainAxisSize.min,
                                      children: [
                                        Icon(Icons.hourglass_top_rounded,
                                            color: Colors.orange,
                                            size: 16),
                                        SizedBox(width: 4),
                                        Text('Request Sent',
                                            style: TextStyle(
                                                color: Colors.orange,
                                                fontWeight:
                                                    FontWeight.bold,
                                                fontSize: 13)),
                                      ],
                                    ),
                                  )
                                : GestureDetector(
                                    onTap: _isLoading
                                        ? null
                                        : _addBuddy,
                                    child: Container(
                                      padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8),
                                      decoration: BoxDecoration(
                                        color: kPrimary,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: const Text('Request',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 13)),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 40),

                    // Divider
                    Row(
                      children: [
                        Expanded(
                            child: Divider(
                                color: Colors.grey.shade200)),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14),
                          child: Text('or',
                              style: TextStyle(
                                  color: Colors.grey.shade400)),
                        ),
                        Expanded(
                            child: Divider(
                                color: Colors.grey.shade200)),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Go solo option
                    GestureDetector(
                      onTap: () => _finish(solo: true),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: kPrimary.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color:
                                  kPrimary.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: kPrimary.withValues(alpha: 0.1),
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                  Icons.person_rounded,
                                  color: kPrimary,
                                  size: 24),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "I'll hold myself accountable",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xFF1A1A2E),
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Start solo — add a buddy anytime',
                                    style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: kPrimary),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),

            // Bottom button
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
                  onPressed: _isLoading ? null : () => _finish(),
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
                      : const Text(
                          "Let's go!",
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600),
                        ),
                ),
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
