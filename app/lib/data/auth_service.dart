import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firestore_service.dart';
import 'models.dart';

/// Firebase Auth (email/password + Google) — same accounts as the web app.
class AuthService {
  AuthService(this._firestore, [FirebaseAuth? auth, GoogleSignIn? google])
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn();

  final FirestoreService _firestore;
  final FirebaseAuth _auth;
  final GoogleSignIn _google;

  Stream<User?> get authState => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Sign up, then create the account documents (users + private + public).
  Future<UserDoc> signUp(String name, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    return _firestore.createAccountDocs(user.uid, name, email.trim());
  }

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  /// Google sign-in. Creates account docs on first sign-in, like the web app.
  Future<void> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) throw Exception('Google sign-in cancelled.');
    final googleAuth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final cred = await _auth.signInWithCredential(credential);
    final user = cred.user!;
    final existing = await _firestore.getUser(user.uid);
    if (existing == null) {
      await _firestore.createAccountDocs(
        user.uid,
        user.displayName ?? '',
        user.email ?? account.email,
      );
    }
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }

  /// Permanently delete the account: Firestore docs first, then the Auth user.
  /// May throw `requires-recent-login` — caller asks the user to sign in again.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _firestore.deleteAccountDocs(user.uid);
    await user.delete();
    await _google.signOut();
  }
}

/// Friendly auth error text (mirrors the web app's `authErrorMessage`).
String authErrorMessage(Object err) {
  if (err is FirebaseAuthException) {
    return switch (err.code) {
      'invalid-email' => 'That email address does not look valid.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account exists with that email. Try signing up.',
      'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
      'email-already-in-use' => 'An account already exists with that email. Try logging in.',
      'weak-password' => 'Password is too weak — use at least 6 characters.',
      'too-many-requests' => 'Too many attempts. Please wait a bit and try again.',
      'network-request-failed' => 'Network error. Check your connection and try again.',
      'requires-recent-login' =>
        'For security, please log out, log in again, then delete your account.',
      _ => err.message ?? 'Something went wrong. Please try again.',
    };
  }
  return err.toString().replaceFirst('Exception: ', '');
}
