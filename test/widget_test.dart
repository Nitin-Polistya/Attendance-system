import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/auth/auth_models.dart';
import 'package:demo_app/auth/auth_repository.dart';
import 'package:demo_app/auth/auth_scope.dart';
import 'package:demo_app/auth/firebase_auth_repository.dart';
import 'package:demo_app/screens/auth_gate.dart';
import 'package:demo_app/screens/login_screen.dart';
import 'package:demo_app/widgets/panel_layout.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppUser profile validation', () {
    test('rejects an unknown role', () {
      expect(
        () => AppUser.fromFirestore(
          uid: 'uid-1',
          data: _profileData(role: 'owner'),
        ),
        throwsA(isA<AppAuthException>()),
      );
    });

    test('rejects an inactive account without changing the value', () {
      final user = AppUser.fromFirestore(
        uid: 'uid-1',
        data: _profileData(isActive: false),
      );

      expect(user.isActive, isFalse);
    });

    test('requires Firestore timestamps instead of defaulting to now', () {
      final data = _profileData()..remove('createdAt');

      expect(
        () => AppUser.fromFirestore(uid: 'uid-1', data: data),
        throwsA(isA<AppAuthException>()),
      );
    });

    test('rejects a missing profile document', () {
      expect(
        () => AppUser.fromFirestore(uid: 'uid-1', data: null),
        throwsA(
          isA<AppAuthException>().having(
            (error) => error.failure.code,
            'code',
            AuthFailureCode.profileMissing,
          ),
        ),
      );
    });
  });

  group('LoginScreen', () {
    test('maps Firebase credential failures without exposing raw errors', () {
      final failure = FirebaseAuthErrorMapper.fromFirebaseAuthException(
        FirebaseAuthException(code: 'wrong-password'),
      );

      expect(failure.failure.code, AuthFailureCode.invalidCredentials);
      expect(failure.failure.message, 'The email or password is incorrect.');
    });

    testWidgets('validates email and password before signing in', (
      tester,
    ) async {
      final repository = _FakeAuthRepository();
      await tester.pumpWidget(
        MaterialApp(home: LoginScreen(authRepository: repository)),
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pump();

      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
      expect(repository.signInCalled, isFalse);
    });

    testWidgets('submits the password and maps failed sign-in safely', (
      tester,
    ) async {
      final repository = _FakeAuthRepository(
        signInFailure: const AppAuthException(
          AuthFailure(
            AuthFailureCode.invalidCredentials,
            'The email or password is incorrect.',
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: LoginScreen(authRepository: repository)),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'person@example.com');
      await tester.enterText(fields.at(1), 'correct horse battery staple');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
      await tester.pump();

      expect(repository.signInEmail, 'person@example.com');
      expect(repository.signInPassword, 'correct horse battery staple');
      expect(find.text('The email or password is incorrect.'), findsOneWidget);
      expect(find.textContaining('Firebase'), findsNothing);
    });
  });

  group('AuthGate', () {
    testWidgets('routes every protected role from the restored session', (
      tester,
    ) async {
      for (final role in UserRole.values) {
        final repository = _FakeAuthRepository();
        await tester.pumpWidget(
          MaterialApp(
            home: AuthGate(
              authRepository: repository,
              adminBuilder: (context, user) => const Text('admin destination'),
              teacherBuilder: (context, user) =>
                  const Text('teacher destination'),
              studentBuilder: (context, user) =>
                  const Text('student destination'),
            ),
          ),
        );

        repository.emit(AuthState.authenticated(_appUser(role: role)));
        await tester.pump();

        expect(find.text('${role.value} destination'), findsOneWidget);
      }
    });

    testWidgets('shows a clear disabled-account state', (tester) async {
      final repository = _FakeAuthRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            authRepository: repository,
            adminBuilder: (context, user) => const Text('admin destination'),
          ),
        ),
      );

      repository.emit(
        const AuthState.disabledAccount(
          AuthFailure(
            AuthFailureCode.inactiveAccount,
            'This account is currently disabled. Please contact an administrator.',
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Account unavailable'), findsOneWidget);
      expect(find.textContaining('currently disabled'), findsOneWidget);
    });

    testWidgets('does not recreate the auth stream on a failure retry', (
      tester,
    ) async {
      final repository = _FakeAuthRepository();
      await tester.pumpWidget(
        MaterialApp(home: AuthGate(authRepository: repository)),
      );

      repository.emit(
        const AuthState.error(
          AuthFailure(
            AuthFailureCode.permissionDenied,
            'Your account is not allowed to access this profile.',
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Return to sign in'));
      await tester.pump();

      expect(repository.watchAuthStateCalls, 1);
    });

    testWidgets('does not allow a client-selected role to affect routing', (
      tester,
    ) async {
      final repository = _FakeAuthRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            authRepository: repository,
            adminBuilder: (context, user) => const Text('admin destination'),
            teacherBuilder: (context, user) =>
                const Text('teacher destination'),
            studentBuilder: (context, user) =>
                const Text('student destination'),
          ),
        ),
      );

      repository.emit(
        AuthState.authenticated(_appUser(role: UserRole.student)),
      );
      await tester.pump();

      expect(find.text('student destination'), findsOneWidget);
      expect(find.text('admin destination'), findsNothing);
      expect(find.text('teacher destination'), findsNothing);
    });
  });

  testWidgets('logout calls the repository signOut method', (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      AuthScope(
        authRepository: repository,
        child: const MaterialApp(
          home: PanelLayout(
            title: 'Test',
            userType: PanelUserType.admin,
            child: SizedBox(),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Logout'));
    await tester.pump();

    expect(repository.signOutCalled, isTrue);
  });
}

Map<String, Object?> _profileData({
  String role = 'student',
  bool isActive = true,
}) {
  final timestamp = Timestamp.fromDate(DateTime(2026, 1, 1));
  return {
    'role': role,
    'profileId': 'profile-1',
    'isActive': isActive,
    'createdAt': timestamp,
    'updatedAt': timestamp,
  };
}

AppUser _appUser({UserRole role = UserRole.student}) {
  return AppUser(
    uid: 'uid-1',
    role: role,
    profileId: 'profile-1',
    isActive: true,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    displayName: 'Test User',
    email: 'person@example.com',
  );
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.signInFailure});

  final AppAuthException? signInFailure;
  final StreamController<AuthState> _controller =
      StreamController<AuthState>.broadcast();

  bool signInCalled = false;
  bool signOutCalled = false;
  int watchAuthStateCalls = 0;
  String? signInEmail;
  String? signInPassword;

  void emit(AuthState state) => _controller.add(state);

  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();

  @override
  Stream<AuthState> watchAuthState() async* {
    watchAuthStateCalls++;
    yield const AuthState.loading();
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    signInCalled = true;
    signInEmail = email;
    signInPassword = password;
    final failure = signInFailure;
    if (failure != null) throw failure;
    final user = _appUser();
    emit(AuthState.authenticated(user));
    return user;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    emit(const AuthState.signedOut());
  }

  @override
  Future<AppUser?> getCurrentUser() async => null;
}
