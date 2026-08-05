import 'auth_models.dart';

abstract interface class AuthRepository {
  Stream<AppUser?> authStateChanges();

  Stream<AuthState> watchAuthState();

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();

  Future<AppUser?> getCurrentUser();
}
