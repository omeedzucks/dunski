import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String displayName,
    required String username,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) return null;

      await userCredential.user!.updateProfile(displayName: displayName);
      await userCredential.user!.reload();

      final userModel = UserModel(
        id: userCredential.user!.uid,
        email: email,
        displayName: displayName,
        username: username.toLowerCase().trim(),
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .set(userModel.toMap());

      return userModel;
    } catch (e) {
      print('Error signing up: $e');
      rethrow;
    }
  }

  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) return null;

      final doc = await _firestore
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (!doc.exists) return null;

      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      print('Error signing in: $e');
      rethrow;
    }
  }

  /// Sign in using either an email address or a username + password.
  Future<UserModel?> signInWithUsernameOrEmail({
    required String usernameOrEmail,
    required String password,
  }) async {
    final input = usernameOrEmail.trim();
    String email;

    if (input.contains('@')) {
      email = input;
    } else {
      // Look up email by username
      final query = await _firestore
          .collection('users')
          .where('username', isEqualTo: input.toLowerCase())
          .limit(1)
          .get();
      if (query.docs.isEmpty) {
        throw Exception('No account found with that username.');
      }
      email = query.docs.first.data()['email'] as String;
    }

    return signIn(email: email, password: password);
  }

  /// Returns (userModel, isNewUser). isNewUser is true if this is the first
  /// time this Google account has signed in — caller should send them to onboarding.
  Future<(UserModel?, bool)> signInWithGoogle() async {
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return (null, false); // user cancelled

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      if (userCredential.user == null) return (null, false);

      final uid = userCredential.user!.uid;
      final doc = await _firestore.collection('users').doc(uid).get();

      if (doc.exists) {
        return (UserModel.fromMap(doc.data()!), false);
      }

      // New Google user — return a suggested profile WITHOUT saving to Firestore.
      // The caller navigates to the profile setup screen so the user can
      // customise their name and username before the doc is created.
      final email = userCredential.user!.email ?? '';
      final suggestedName =
          userCredential.user!.displayName ?? email.split('@').first;
      final suggestedUsername = email
          .split('@')
          .first
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '');

      final suggested = UserModel(
        id: uid,
        email: email,
        displayName: suggestedName,
        username: suggestedUsername,
        createdAt: DateTime.now(),
      );

      return (suggested, true);
    } catch (e) {
      print('Error signing in with Google: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }

  Future<UserModel?> getUserProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }

  Future<void> updateFCMToken(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'fcmToken': token,
      });
    } catch (e) {
      print('Error updating FCM token: $e');
    }
  }
}
