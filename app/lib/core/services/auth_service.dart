import '../../data/models/app_user.dart';

/// Everything the app needs from an authentication provider.
/// Phase 3 provides a Firebase implementation; controllers depend only on
/// this interface.
abstract interface class AuthService {
  AppUser? get currentUser;

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  });

  Future<AppUser> signInWithGoogle();
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
  Future<void> sendEmailVerification();

  /// Re-reads the account (to see if the email link was opened).
  Future<AppUser> reloadUser();

  Future<void> changePassword({required String current, required String next});

  Future<AppUser> updateProfile({
    required String name,
    String? phone,
    String? bio,
  });

  Future<void> deleteAccount();
}
