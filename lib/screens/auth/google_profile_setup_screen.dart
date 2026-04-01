import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../onboarding/intro_screens.dart';

const Color kPrimary = Color(0xFFF5956A);

/// Shown after Google Sign-In for new users so they can confirm / change
/// their display name and pick a unique username before we create their
/// Firestore document and send them through onboarding.
class GoogleProfileSetupScreen extends StatefulWidget {
  final UserModel suggestedProfile;

  const GoogleProfileSetupScreen({super.key, required this.suggestedProfile});

  @override
  State<GoogleProfileSetupScreen> createState() =>
      _GoogleProfileSetupScreenState();
}

class _GoogleProfileSetupScreenState extends State<GoogleProfileSetupScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  bool _isLoading = false;

  // Username availability
  bool _checkingUsername = false;
  bool? _usernameAvailable;
  String _lastCheckedUsername = '';

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.suggestedProfile.displayName);
    _usernameController =
        TextEditingController(text: widget.suggestedProfile.username);
    // Check the pre-filled username right away
    Future.microtask(_checkUsername);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  String? _validateUsernameFormat(String value) {
    if (value.length < 3) return 'At least 3 characters';
    if (value.length > 20) return 'Max 20 characters';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      return 'Only letters, numbers, and _';
    }
    return null;
  }

  Future<void> _checkUsername() async {
    final username = _usernameController.text.trim();
    if (username == _lastCheckedUsername) return;
    if (_validateUsernameFormat(username) != null) {
      setState(() => _usernameAvailable = null);
      return;
    }
    setState(() {
      _checkingUsername = true;
      _usernameAvailable = null;
    });
    _lastCheckedUsername = username;
    final available = await DatabaseService().isUsernameAvailable(username);
    if (mounted && _usernameController.text.trim() == username) {
      setState(() {
        _usernameAvailable = available;
        _checkingUsername = false;
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }

    final formatError = _validateUsernameFormat(username);
    if (formatError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(formatError)));
      return;
    }

    setState(() => _isLoading = true);

    // Final availability check
    final available = await DatabaseService().isUsernameAvailable(username);
    if (!available) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _usernameAvailable = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That username is taken — try another')),
        );
      }
      return;
    }

    try {
      final userModel = UserModel(
        id: widget.suggestedProfile.id,
        email: widget.suggestedProfile.email,
        displayName: name,
        username: username.toLowerCase(),
        createdAt: widget.suggestedProfile.createdAt,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userModel.id)
          .set(userModel.toMap());

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const IntroScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),
              // Google avatar placeholder
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: kPrimary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: kPrimary, size: 38),
                ),
              ),
              const SizedBox(height: 24),
              const Center(
                child: Text(
                  'Almost there!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Choose how you\'ll appear in the app',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // Name field
              const Text(
                'Your name',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style:
                    const TextStyle(fontSize: 15, color: Color(0xFF1A1A2E)),
                decoration: InputDecoration(
                  hintText: 'e.g. Jordan Smith',
                  hintStyle: TextStyle(
                      color: Colors.grey.shade400, fontSize: 15),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: kPrimary, width: 1.5),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 20),

              // Username field
              const Text(
                'Username',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _usernameController,
                style:
                    const TextStyle(fontSize: 15, color: Color(0xFF1A1A2E)),
                onChanged: (_) {
                  setState(() => _usernameAvailable = null);
                  Future.delayed(
                      const Duration(milliseconds: 600), _checkUsername);
                },
                decoration: InputDecoration(
                  hintText: 'e.g. jordansmith',
                  hintStyle: TextStyle(
                      color: Colors.grey.shade400, fontSize: 15),
                  prefixText: '@',
                  prefixStyle: const TextStyle(
                      color: kPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600),
                  suffixIcon: _checkingUsername
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: kPrimary),
                          ),
                        )
                      : _usernameAvailable == null
                          ? null
                          : Icon(
                              _usernameAvailable!
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: _usernameAvailable!
                                  ? Colors.green
                                  : Colors.red,
                              size: 22,
                            ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: _usernameAvailable == false
                          ? Colors.red.shade300
                          : _usernameAvailable == true
                              ? Colors.green.shade300
                              : Colors.grey.shade300,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: kPrimary, width: 1.5),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              if (_usernameAvailable == false)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    'That username is taken',
                    style: TextStyle(
                        color: Colors.red.shade600, fontSize: 12),
                  ),
                ),
              if (_usernameAvailable == true)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    'Username is available!',
                    style: TextStyle(
                        color: Colors.green.shade600, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 40),

              // Continue button
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimary.withValues(alpha: 0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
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
                          'Continue',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
