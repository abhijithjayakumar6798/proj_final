import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  // Singleton
  static final AuthService _instance = AuthService._();
  factory AuthService() => _instance;
  AuthService._();

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  // ── Getters ──────────────────────────────────────────────────────────────

  User? get currentUser => _firebaseAuth.currentUser;
  bool get isSignedIn => currentUser != null;
  bool get isLoggedIn => currentUser != null;
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  Future<String?> getIdToken() async => await currentUser?.getIdToken();

  String getDisplayName() =>
      currentUser?.displayName ??
      currentUser?.email?.split('@').first ??
      'Student';

  String getEmail() => currentUser?.email ?? '';

  String get username => getDisplayName();
  String get email => getEmail();

  // ── Auth methods ──────────────────────────────────────────────────────────

  Future<void> signInWithEmail(String email, String password) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (credential.user != null && !credential.user!.emailVerified) {
      await _firebaseAuth.signOut();
      throw FirebaseAuthException(
        code: 'email-not-verified',
        message: 'Please verify your email before logging in. Check your inbox.',
      );
    }
  }

  Future<void> signUpWithEmail(String email, String password, String name) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user?.updateDisplayName(name);
    await credential.user?.sendEmailVerification();
  }

  Future<void> signIn({required String email, required String password}) =>
      signInWithEmail(email, password);

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) =>
      signUpWithEmail(email, password, fullName);

  Future<void> resetPassword(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() async => await _firebaseAuth.signOut();

  // Google Sign-In placeholder
  Future<void> signInWithGoogle() async {
    throw UnimplementedError(
        'Google Sign-In requires the google_sign_in package. Add it to pubspec.yaml to enable.');
  }

  // ── Error helper ──────────────────────────────────────────────────────────

  String friendlyError(String raw) {
    final code = raw.toLowerCase();
    if (code.contains('user-not-found') || code.contains('no user record'))
      return 'No account found with this email address. Please sign up first.';
    if (code.contains('wrong-password') || code.contains('incorrect password'))
      return 'Incorrect password. Please double-check and try again.';
    if (code.contains('invalid-credential') || code.contains('invalid login credentials'))
      return 'Incorrect email or password. Please check your details and try again.';
    if (code.contains('email-already-in-use') || code.contains('already exists'))
      return 'An account already exists with this email address. Please log in instead.';
    if (code.contains('invalid-email') || code.contains('badly formatted'))
      return 'Please enter a valid email address (e.g. name@example.com).';
    if (code.contains('weak-password') || code.contains('password should be'))
      return 'Your password is too weak. Please use at least 6 characters.';
    if (code.contains('too-many-requests') || code.contains('too many'))
      return 'Too many failed attempts. Please wait a few minutes and try again.';
    if (code.contains('email-not-verified'))
      return 'Your email is not verified yet. Check your inbox for the verification link.';
    if (code.contains('network-request-failed') || code.contains('network error'))
      return 'Network error. Please check your internet connection and try again.';
    if (code.contains('operation-not-allowed'))
      return 'Email sign-in is currently disabled. Please contact support.';
    if (code.contains('user-disabled'))
      return 'This account has been disabled. Please contact support.';
    if (code.contains('expired') || code.contains('token'))
      return 'Your session has expired. Please log in again.';
    // Fall back to showing the raw message if it looks readable
    if (raw.length < 120 && !raw.contains('Exception') && !raw.contains('firebase'))
      return raw;
    return 'Sign in failed. Please check your details and try again.';
  }
}