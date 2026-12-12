import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/models/app_user.dart';
import '../errors/app_exception.dart';
import 'auth_service.dart';

/// Real authentication through Firebase (Phase 3). Passwords never touch our
/// code after being handed to Firebase; verification and reset emails are sent
/// by Firebase as links.
///
/// Phone and bio are not stored in Firebase. Until Phase 8 connects the
/// profile to MySQL they are kept in memory for the running session only.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({fb.FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? fb.FirebaseAuth.instance,
        _google = google ?? GoogleSignIn();

  final fb.FirebaseAuth _auth;
  final GoogleSignIn _google;
  final Map<String, ({String? phone, String? bio})> _extras = {};

  @override
  AppUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : _map(user);
  }

  /// Fresh ID token for API calls (the Firebase SDK refreshes it when needed).
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        return _map(cred.user!);
      });

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = cred.user!;
        await user.updateDisplayName(name.trim());
        await user.reload();
        _extras[user.uid] = (phone: phone, bio: null);
        return _map(_auth.currentUser!);
      });

  @override
  Future<AppUser> signInWithGoogle() => _guard(() async {
        final account = await _google.signIn();
        if (account == null) {
          throw const AuthException('Google sign-in was cancelled.');
        }
        final tokens = await account.authentication;
        final cred = await _auth.signInWithCredential(
          fb.GoogleAuthProvider.credential(
            accessToken: tokens.accessToken,
            idToken: tokens.idToken,
          ),
        );
        return _map(cred.user!);
      });

  @override
  Future<void> signOut() async {
    // Sign out of Google too so the account chooser appears next time.
    try {
      await _google.signOut();
    } on Object {
      // Not signed in with Google; nothing to do.
    }
    await _auth.signOut();
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sendEmailVerification() =>
      _guard(() => _requireUser().sendEmailVerification());

  @override
  Future<AppUser> reloadUser() => _guard(() async {
        final user = _requireUser();
        await user.reload();
        // Refresh the ID token so the backend also sees email_verified = true.
        await _auth.currentUser?.getIdToken(true);
        return _map(_auth.currentUser!);
      });

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) =>
      _guard(() async {
        final user = _requireUser();
        final email = user.email;
        if (email == null) {
          throw const AuthException(
              'Password change is not available for this account.');
        }
        await user.reauthenticateWithCredential(
          fb.EmailAuthProvider.credential(email: email, password: current),
        );
        await user.updatePassword(next);
      });

  @override
  Future<AppUser> updateProfile({
    required String name,
    String? phone,
    String? bio,
  }) =>
      _guard(() async {
        final user = _requireUser();
        await user.updateDisplayName(name.trim());
        await user.reload();
        _extras[user.uid] = (phone: phone, bio: bio);
        return _map(_auth.currentUser!);
      });

  @override
  Future<void> deleteAccount() => _guard(() async {
        final user = _requireUser();
        await user.delete();
        _extras.remove(user.uid);
        await signOut();
      });

  fb.User _requireUser() =>
      _auth.currentUser ?? (throw const AuthException('You are signed out.'));

  AppUser _map(fb.User user) {
    final email = user.email ?? '';
    final extra = _extras[user.uid];
    final display = user.displayName?.trim();
    return AppUser(
      uid: user.uid,
      name: (display == null || display.isEmpty)
          ? (email.split('@').first)
          : display,
      email: email,
      emailVerified: user.emailVerified,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
      phone: extra?.phone,
      bio: extra?.bio,
    );
  }

  /// Converts Firebase errors into short, safe messages.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  static String _message(String code) => switch (code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'invalid-email' =>
          'Incorrect email or password.',
        'email-already-in-use' => 'An account with this email already exists.',
        'weak-password' => 'Password is too weak. Use at least 8 characters.',
        'too-many-requests' =>
          'Too many attempts. Please wait a few minutes and try again.',
        'network-request-failed' =>
          'No internet connection. Check your network and try again.',
        'user-disabled' => 'This account has been disabled.',
        'requires-recent-login' =>
          'Please sign out and sign in again, then retry.',
        'account-exists-with-different-credential' =>
          'This email is registered with a different sign-in method.',
        'operation-not-allowed' =>
          'This sign-in method is not enabled yet.',
        _ => 'Authentication failed. Please try again.',
      };
}
