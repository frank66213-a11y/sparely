import 'package:firebase_auth/firebase_auth.dart';

/// Wraps FirebaseAuth so screens never touch the SDK directly.
/// FirebaseAuth.instance is only accessed at call time, which keeps
/// widget construction Firebase-free (important for widget tests).
class AuthService {
  const AuthService();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn({required String email, required String password}) {
    return _guard(() => _auth.signInWithEmailAndPassword(
        email: email, password: password));
  }

  Future<void> signUp({required String email, required String password}) {
    return _guard(() => _auth.createUserWithEmailAndPassword(
        email: email, password: password));
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> _guard(Future<UserCredential> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e.code));
    }
  }

  static String _messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account already exists with that email.';
      case 'weak-password':
        return 'Password is too weak — use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Try again in a moment.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
