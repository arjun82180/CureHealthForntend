import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _google = GoogleSignIn();
  static final _db = FirebaseFirestore.instance;

  static User? get user => _auth.currentUser;
  static Stream<User?> get stream => _auth.authStateChanges();

  /// Email sign up + send verification email
  static Future<String?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password,
      );
      await cred.user?.updateDisplayName(name);
      await cred.user?.sendEmailVerification();
      await _saveProfile(cred.user!, name);
      return null; // success
    } on FirebaseAuthException catch (e) {
      return _err(e);
    }
  }

  /// Email sign in (requires verified email)
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email, password: password,
      );
      if (!cred.user!.emailVerified) {
        await _auth.signOut();
        return 'Please verify your email first.\nCheck your inbox for the verification link.';
      }
      await _db.collection('users').doc(cred.user!.uid)
          .update({'lastLogin': FieldValue.serverTimestamp()});
      return null;
    } on FirebaseAuthException catch (e) {
      return _err(e);
    }
  }

  /// Google sign in
  static Future<String?> signInWithGoogle() async {
    try {
      final gUser = await _google.signIn();
      if (gUser == null) return 'Sign-in cancelled.';
      final gAuth = await gUser.authentication;
      final cred = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );
      final uc = await _auth.signInWithCredential(cred);
      await _saveProfile(uc.user!, uc.user!.displayName ?? 'User', isGoogle: true);
      return null;
    } catch (e) {
      return 'Google sign-in failed. Please try again.';
    }
  }

  static Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }

  static Future<void> resendVerification() async =>
      await _auth.currentUser?.sendEmailVerification();

  static Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      return _err(e);
    }
  }

  static Future<void> _saveProfile(User u, String name, {bool isGoogle = false}) async {
    final ref = _db.collection('users').doc(u.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'uid': u.uid,
        'email': u.email,
        'displayName': name,
        'photoUrl': u.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'totalChecks': 0,
        'provider': isGoogle ? 'google' : 'email',
      });
    } else {
      await ref.update({
        'lastLogin': FieldValue.serverTimestamp(),
        'photoUrl': u.photoURL ?? snap['photoUrl'],
        'displayName': name,
      });
    }
  }

  // Save a health check to history
  static Future<void> saveHealthCheck(Map<String, dynamic> data) async {
    final uid = user?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).collection('history').add({
      ...data,
      'userId': uid,
      'timestamp': FieldValue.serverTimestamp(),
    });
    await _db.collection('users').doc(uid)
        .update({'totalChecks': FieldValue.increment(1)});
  }

  // Get health check history
  static Stream<QuerySnapshot> getHistory() {
    final uid = user?.uid ?? '';
    return _db
        .collection('users')
        .doc(uid)
        .collection('history')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots();
  }

  static String _err(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password': return 'Password must be at least 6 characters.';
      case 'email-already-in-use': return 'An account with this email already exists.';
      case 'invalid-email': return 'Please enter a valid email address.';
      case 'user-not-found': return 'No account found with this email.';
      case 'wrong-password': return 'Incorrect password. Please try again.';
      case 'too-many-requests': return 'Too many attempts. Please try again later.';
      case 'network-request-failed': return 'Network error. Check your connection.';
      default: return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
