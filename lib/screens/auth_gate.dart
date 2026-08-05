import 'package:flutter/material.dart';

import 'package:demo_app/auth/auth_models.dart';
import 'package:demo_app/auth/auth_repository.dart';
import 'package:demo_app/screens/admin/admin_dashboard.dart';
import 'package:demo_app/screens/login_screen.dart';
import 'package:demo_app/screens/student/student_dashboard.dart';
import 'package:demo_app/screens/teacher/teacher_dashboard.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

typedef AuthenticatedScreenBuilder =
    Widget Function(BuildContext context, AppUser user);

Widget buildAuthenticatedDashboard(AppUser user) {
  switch (user.role) {
    case UserRole.admin:
      return const AdminDashboard();
    case UserRole.teacher:
      return TeacherDashboard(
        teacherId: user.profileId,
        teacherName: user.displayName ?? user.profileId,
      );
    case UserRole.student:
      return StudentDashboard(student: _studentCompatibilityModel(user));
  }
}

StudentModel _studentCompatibilityModel(AppUser user) {
  final semesterText = user.semester;
  final semester = semesterText == null ? null : int.tryParse(semesterText);
  if (semester == null) {
    throw const SchemaException(
      collection: 'users',
      documentId: '<authenticated user>',
      field: 'semester',
      message: 'student compatibility routing requires a numeric semester',
    );
  }
  final branchId = user.branchId;
  if (branchId == null || branchId.trim().isEmpty) {
    throw const SchemaException(
      collection: 'users',
      documentId: '<authenticated user>',
      field: 'branchId',
      message: 'student compatibility routing requires a branch ID',
    );
  }
  return StudentModel(
    id: user.profileId,
    name: user.displayName ?? user.email ?? user.profileId,
    rollNo: user.rollNumber ?? user.profileId,
    branchId: branchId,
    semester: semester,
    email: user.email ?? '',
    phone: user.phone ?? '',
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authRepository,
    this.adminBuilder,
    this.teacherBuilder,
    this.studentBuilder,
  });

  final AuthRepository authRepository;
  final AuthenticatedScreenBuilder? adminBuilder;
  final AuthenticatedScreenBuilder? teacherBuilder;
  final AuthenticatedScreenBuilder? studentBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _showLoginAfterFailure = false;
  late Stream<AuthState> _authStateStream;

  @override
  void initState() {
    super.initState();
    _authStateStream = widget.authRepository.watchAuthState();
  }

  @override
  void didUpdateWidget(covariant AuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authRepository != widget.authRepository) {
      _authStateStream = widget.authRepository.watchAuthState();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authStateStream,
      initialData: const AuthState.loading(),
      builder: (context, snapshot) {
        final state = snapshot.data ?? const AuthState.loading();

        switch (state.status) {
          case AuthStatus.loading:
            return const _LoadingScreen();
          case AuthStatus.signedOut:
            if (_showLoginAfterFailure) {
              _showLoginAfterFailure = false;
            }
            return LoginScreen(authRepository: widget.authRepository);
          case AuthStatus.authenticated:
            final user = state.user!;
            _showLoginAfterFailure = false;
            return _buildAuthenticatedScreen(context, user);
          case AuthStatus.invalidProfile:
          case AuthStatus.disabledAccount:
          case AuthStatus.error:
            if (_showLoginAfterFailure) {
              return LoginScreen(
                authRepository: widget.authRepository,
                initialError: state.failure?.message,
              );
            }
            return _AuthProblemScreen(
              failure: state.failure,
              onTryAnotherAccount: () {
                setState(() => _showLoginAfterFailure = true);
              },
            );
        }
      },
    );
  }

  Widget _buildAuthenticatedScreen(BuildContext context, AppUser user) {
    switch (user.role) {
      case UserRole.admin:
        return widget.adminBuilder?.call(context, user) ??
            buildAuthenticatedDashboard(user);
      case UserRole.teacher:
        return widget.teacherBuilder?.call(context, user) ??
            buildAuthenticatedDashboard(user);
      case UserRole.student:
        return widget.studentBuilder?.call(context, user) ??
            buildAuthenticatedDashboard(user);
    }
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _AuthProblemScreen extends StatelessWidget {
  const _AuthProblemScreen({
    required this.failure,
    required this.onTryAnotherAccount,
  });

  final AuthFailure? failure;
  final VoidCallback onTryAnotherAccount;

  @override
  Widget build(BuildContext context) {
    final isDisabled =
        failure?.code == AuthFailureCode.inactiveAccount ||
        failure?.code == AuthFailureCode.userDisabled;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDisabled ? Icons.block_rounded : Icons.account_circle,
                  size: 64,
                  color: Colors.blueGrey,
                ),
                const SizedBox(height: 16),
                Text(
                  isDisabled ? 'Account unavailable' : 'Profile unavailable',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  failure?.message ??
                      'We could not load your account profile. Please try again or contact an administrator.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onTryAnotherAccount,
                  child: const Text('Return to sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'The application could not start its secure services. Please try again later.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
