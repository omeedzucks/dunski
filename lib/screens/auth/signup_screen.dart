import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../home/home_screen.dart';
import '../onboarding/intro_screens.dart';
import 'google_profile_setup_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  // Username availability state
  bool _checkingUsername = false;
  bool? _usernameAvailable; // null = not checked yet
  String _lastCheckedUsername = '';

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Validate username format (letters, numbers, underscores, 3-20 chars)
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
    final available =
        await DatabaseService().isUsernameAvailable(username);
    if (mounted && _usernameController.text.trim() == username) {
      setState(() {
        _usernameAvailable = available;
        _checkingUsername = false;
      });
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isGoogleLoading = true);
    try {
      final (user, isNewUser) = await _authService.signInWithGoogle();
      if (user == null) return; // cancelled
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => isNewUser
                ? GoogleProfileSetupScreen(suggestedProfile: user)
                : const HomeScreen(),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google sign-in failed: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;

    final username = _usernameController.text.trim();
    final formatError = _validateUsernameFormat(username);
    if (formatError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(formatError)));
      return;
    }

    // Check availability if not already verified
    if (_usernameAvailable != true) {
      setState(() => _isLoading = true);
      final available =
          await DatabaseService().isUsernameAvailable(username);
      if (!available) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _usernameAvailable = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('That username is taken — try another one')),
          );
        }
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      await _authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _nameController.text.trim(),
        username: username,
      );
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const IntroScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Signup failed: ${e.toString()}')),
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
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _buildTopBar(context, 'Sign Up'),
                const SizedBox(height: 8),
                _buildDecorativeDots(),
                const SizedBox(height: 8),
                const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Fill in your info to get started',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),

                // Name
                _buildTextField(
                  controller: _nameController,
                  hint: 'Your name',
                ),
                const SizedBox(height: 16),

                // Username
                _buildUsernameField(),
                const SizedBox(height: 16),

                // Email
                _buildTextField(
                  controller: _emailController,
                  hint: 'Email address',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),

                // Password
                _buildTextField(
                  controller: _passwordController,
                  hint: 'Password',
                  obscureText: true,
                ),
                const SizedBox(height: 28),

                _buildPrimaryButton(
                  label: 'Sign Up',
                  isLoading: _isLoading,
                  onPressed: _signup,
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'or sign up with',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    onTap: _isGoogleLoading ? null : _signInWithGoogle,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.shade200,
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: _isGoogleLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text(
                                'G',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4285F4),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: RichText(
                      text: TextSpan(
                        text: 'Have an Account? ',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 14,
                        ),
                        children: const [
                          TextSpan(
                            text: 'Sign In',
                            style: TextStyle(
                              color: kPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUsernameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _usernameController,
          style: const TextStyle(fontSize: 15, color: Color(0xFF1A1A2E)),
          onChanged: (_) {
            setState(() => _usernameAvailable = null);
            Future.delayed(const Duration(milliseconds: 600), _checkUsername);
          },
          decoration: InputDecoration(
            hintText: 'Username (e.g. omeed_k)',
            hintStyle:
                TextStyle(color: Colors.grey.shade400, fontSize: 15),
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
              borderSide: BorderSide(color: Colors.grey.shade300),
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
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Username is required';
            }
            return _validateUsernameFormat(value.trim());
          },
        ),
        if (_usernameAvailable == false)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              'That username is taken',
              style: TextStyle(color: Colors.red.shade600, fontSize: 12),
            ),
          ),
        if (_usernameAvailable == true)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              'Username is available!',
              style:
                  TextStyle(color: Colors.green.shade600, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildTopBar(BuildContext context, String title) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade300),
                color: Colors.white,
              ),
              child: const Icon(Icons.chevron_left,
                  size: 22, color: Color(0xFF1A1A2E)),
            ),
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A2E),
          ),
        ),
      ],
    );
  }

  Widget _buildDecorativeDots() {
    return SizedBox(
      height: 48,
      child: Stack(
        children: [
          Positioned(
            right: 48,
            top: 4,
            child: _dot(const Color(0xFFFFD166), 10),
          ),
          Positioned(
            right: 12,
            top: 18,
            child: _dot(const Color(0xFFB8B3F5), 13),
          ),
          Positioned(
            right: 68,
            top: 28,
            child: _dot(const Color(0xFFF5B8C8), 7),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    bool obscureText = false,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 15, color: Color(0xFF1A1A2E)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.grey.shade400, fontSize: 15),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: kPrimary, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'This field is required';
        }
        return null;
      },
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required bool isLoading,
    required VoidCallback onPressed,
  }) {
    return Container(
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
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : Text(
                label,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}
