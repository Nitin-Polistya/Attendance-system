import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import 'auth_models.dart';
import 'auth_repository.dart';

class FirebaseAuthErrorMapper {
  const FirebaseAuthErrorMapper._();

  static AppAuthException fromFirebaseAuthException(
    firebase_auth.FirebaseAuthException error,
  ) {
    final failure = switch (error.code) {
      'invalid-email' ||
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => const AuthFailure(
        AuthFailureCode.invalidCredentials,
        'The email or password is incorrect.',
      ),
      'user-disabled' => const AuthFailure(
        AuthFailureCode.userDisabled,
        'This account is disabled. Please contact an administrator.',
      ),
      'network-request-failed' => const AuthFailure(
        AuthFailureCode.network,
        'Network error. Check your connection and try again.',
      ),
      _ => const AuthFailure(
        AuthFailureCode.unknown,
        'We could not sign you in. Please try again.',
      ),
    };
    return AppAuthException(failure);
  }
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    firebase_auth.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? firebase_auth.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final firebase_auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Stream<AppUser?> authStateChanges() async* {
    await for (final state in watchAuthState()) {
      if (state.status == AuthStatus.authenticated) {
        yield state.user;
      } else if (state.status == AuthStatus.signedOut) {
        yield null;
      }
    }
  }

  @override
  Stream<AuthState> watchAuthState() async* {
    yield const AuthState.loading();

    var suppressNextSignedOut = false;
    await for (final firebaseUser in _auth.authStateChanges()) {
      if (firebaseUser == null) {
        if (suppressNextSignedOut) {
          suppressNextSignedOut = false;
          continue;
        }
        yield const AuthState.signedOut();
        continue;
      }

      try {
        final user = await _loadAppUser(firebaseUser);
        yield AuthState.authenticated(user);
      } on AppAuthException catch (error) {
        suppressNextSignedOut = true;
        await _safeSignOut();
        yield _stateForFailure(error.failure);
      } catch (error) {
        suppressNextSignedOut = true;
        await _safeSignOut();
        yield _stateForFailure(_mapError(error).failure);
      }
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AppAuthException(
          AuthFailure(
            AuthFailureCode.unknown,
            'We could not complete sign-in. Please try again.',
          ),
        );
      }

      try {
        return await _loadAppUser(firebaseUser);
      } catch (error) {
        await _safeSignOut();
        throw _mapError(error);
      }
    } catch (error) {
      await _safeSignOut();
      throw _mapError(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    try {
      return await _loadAppUser(firebaseUser);
    } catch (error) {
      await _safeSignOut();
      throw _mapError(error);
    }
  }

  Future<AppUser> _loadAppUser(firebase_auth.User firebaseUser) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(firebaseUser.uid)
        .get();

    if (!snapshot.exists || snapshot.data() == null) {
      throw const AppAuthException(
        AuthFailure(
          AuthFailureCode.profileMissing,
          'Your account is not provisioned yet. Please contact an administrator.',
        ),
      );
    }

    final user = AppUser.fromFirestore(
      uid: firebaseUser.uid,
      data: Map<String, Object?>.from(snapshot.data()!),
    );

    if (!user.isActive) {
      throw const AppAuthException(
        AuthFailure(
          AuthFailureCode.inactiveAccount,
          'This account is currently disabled. Please contact an administrator.',
        ),
      );
    }

    return user;
  }

  Future<void> _safeSignOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // The original authentication/profile failure is the useful error.
    }
  }

  AuthState _stateForFailure(AuthFailure failure) {
    switch (failure.code) {
      case AuthFailureCode.profileMissing:
      case AuthFailureCode.invalidProfile:
        return AuthState.invalidProfile(failure);
      case AuthFailureCode.inactiveAccount:
      case AuthFailureCode.userDisabled:
        return AuthState.disabledAccount(failure);
      default:
        return AuthState.error(failure);
    }
  }

  AppAuthException _mapError(Object error) {
    if (error is AppAuthException) return error;

    if (error is firebase_auth.FirebaseAuthException) {
      return FirebaseAuthErrorMapper.fromFirebaseAuthException(error);
    }

    if (error is FirebaseException && error.code == 'permission-denied') {
      return const AppAuthException(
        AuthFailure(
          AuthFailureCode.permissionDenied,
          'Your account is not allowed to access this profile.',
        ),
      );
    }

    if (error is TimeoutException) {
      return const AppAuthException(
        AuthFailure(
          AuthFailureCode.network,
          'The request took too long. Check your connection and try again.',
        ),
      );
    }

    return const AppAuthException(
      AuthFailure(
        AuthFailureCode.unknown,
        'We could not complete the request. Please try again.',
      ),
    );
  }
}
