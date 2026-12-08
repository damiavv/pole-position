// Login for Fantasy Mode (Feature 2). Firebase Auth is used only to sign in; the app sends
// the Firebase ID token to the backend, which stores all Fantasy data in its own database.
//
//   FirebaseAuthService - the real login (email + password), after `flutterfire configure`.
//   DevAuthService      - LOCAL TESTING ONLY: run with --dart-define=DEV_AUTH_USER=<name> and a
//                         backend started with FANTASY_DEV_AUTH=1. Sends "dev:<name>" as the token.
//   UnavailableAuthService - Firebase is not set up yet: Fantasy Mode explains this.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

const String devAuthUser = String.fromEnvironment('DEV_AUTH_USER');

abstract class AuthService extends ChangeNotifier {
  /// False when login cannot be used (Firebase not set up).
  bool get available;

  /// Email (or name) of the signed-in user; null when signed out.
  String? get userLabel;
  bool get signedIn => userLabel != null;

  /// Token for the backend's Authorization header; null when signed out.
  Future<String?> idToken();

  Future<void> signIn(String email, String password);
  Future<void> createAccount(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  /// Picks the right implementation at start-up.
  static Future<AuthService> create() async {
    if (devAuthUser.isNotEmpty) return DevAuthService(devAuthUser);
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      return FirebaseAuthService();
    } catch (e) {
      debugPrint('Firebase not available: $e');
      return UnavailableAuthService();
    }
  }
}

/// Error shown to the user, in plain words.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class FirebaseAuthService extends AuthService {
  FirebaseAuthService() {
    _auth.authStateChanges().listen((_) => notifyListeners());
  }
  final _auth = FirebaseAuth.instance;

  @override
  bool get available => true;

  @override
  String? get userLabel => _auth.currentUser == null ? null : (_auth.currentUser!.email ?? 'Signed in');

  @override
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  Future<void> _wrap(Future<void> Function() f) async {
    try {
      await f();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  static String _message(String code) => switch (code) {
    'invalid-email' => 'That email address is not valid.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Wrong email or password.',
    'email-already-in-use' => 'An account with this email already exists. Try signing in.',
    'weak-password' => 'Choose a password with at least 6 characters.',
    'too-many-requests' => 'Too many attempts. Please wait a moment and try again.',
    'network-request-failed' => 'No internet connection.',
    'operation-not-allowed' => 'Email sign-in is not enabled in the Firebase project.',
    _ => 'Sign-in failed ($code).',
  };

  @override
  Future<void> signIn(String email, String password) =>
      _wrap(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> createAccount(String email, String password) =>
      _wrap(() => _auth.createUserWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> sendPasswordReset(String email) => _wrap(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();
}

/// Local testing without Firebase. Starts signed out; any email signs in as [name].
class DevAuthService extends AuthService {
  DevAuthService(this.name, [this._signedIn = false]);
  final String name;
  bool _signedIn;

  @override
  bool get available => true;
  @override
  String? get userLabel => _signedIn ? '$name (test login)' : null;
  @override
  Future<String?> idToken() async => _signedIn ? 'dev:$name' : null;

  @override
  Future<void> signIn(String email, String password) async {
    _signedIn = true;
    notifyListeners();
  }

  @override
  Future<void> createAccount(String email, String password) => signIn(email, password);
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> signOut() async {
    _signedIn = false;
    notifyListeners();
  }
}

class UnavailableAuthService extends AuthService {
  @override
  bool get available => false;
  @override
  String? get userLabel => null;
  @override
  Future<String?> idToken() async => null;
  Never _no() => throw AuthException('Login is not set up yet (Firebase is not connected).');
  @override
  Future<void> signIn(String email, String password) async => _no();
  @override
  Future<void> createAccount(String email, String password) async => _no();
  @override
  Future<void> sendPasswordReset(String email) async => _no();
  @override
  Future<void> signOut() async {}
}
