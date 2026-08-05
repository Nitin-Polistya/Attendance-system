import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  admin('admin'),
  teacher('teacher'),
  student('student');

  const UserRole(this.value);

  final String value;

  static UserRole? tryParse(Object? value) {
    if (value is! String) return null;

    for (final role in UserRole.values) {
      if (role.value == value.toLowerCase()) return role;
    }
    return null;
  }
}

enum AuthFailureCode {
  invalidInput,
  invalidCredentials,
  userDisabled,
  profileMissing,
  invalidProfile,
  inactiveAccount,
  permissionDenied,
  network,
  unknown,
}

class AuthFailure {
  const AuthFailure(this.code, this.message);

  final AuthFailureCode code;
  final String message;
}

class AppAuthException implements Exception {
  const AppAuthException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => failure.message;
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.role,
    required this.profileId,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.displayName,
    this.email,
    this.phone,
    this.branchId,
    this.semester,
    this.rollNumber,
  });

  final String uid;
  final UserRole role;
  final String profileId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // These optional fields are compatibility data for the existing dashboards.
  // Authorization still comes only from role/isActive in users/{uid}.
  final String? displayName;
  final String? email;
  final String? phone;
  final String? branchId;
  final String? semester;
  final String? rollNumber;

  factory AppUser.fromFirestore({
    required String uid,
    required Map<String, Object?>? data,
  }) {
    if (data == null) {
      throw const AppAuthException(
        AuthFailure(
          AuthFailureCode.profileMissing,
          'Your account is not provisioned yet. Please contact an administrator.',
        ),
      );
    }

    final role = UserRole.tryParse(data['role']);
    if (role == null) {
      throw const AppAuthException(
        AuthFailure(
          AuthFailureCode.invalidProfile,
          'Your account profile has an invalid role. Please contact an administrator.',
        ),
      );
    }

    final profileId = data['profileId'];
    if (profileId is! String || profileId.trim().isEmpty) {
      throw const AppAuthException(
        AuthFailure(
          AuthFailureCode.invalidProfile,
          'Your account profile is incomplete. Please contact an administrator.',
        ),
      );
    }

    final isActive = data['isActive'];
    if (isActive is! bool) {
      throw const AppAuthException(
        AuthFailure(
          AuthFailureCode.invalidProfile,
          'Your account profile is incomplete. Please contact an administrator.',
        ),
      );
    }

    return AppUser(
      uid: uid,
      role: role,
      profileId: profileId,
      isActive: isActive,
      createdAt: _requiredTimestamp(data, 'createdAt'),
      updatedAt: _requiredTimestamp(data, 'updatedAt'),
      displayName: _optionalString(data, 'displayName'),
      email: _optionalString(data, 'email'),
      phone: _optionalString(data, 'phone'),
      branchId: _optionalString(data, 'branchId'),
      semester: _optionalString(data, 'semester'),
      rollNumber: _optionalString(data, 'rollNumber'),
    );
  }

  static DateTime _requiredTimestamp(Map<String, Object?> data, String field) {
    final value = data[field];
    if (value is Timestamp) return value.toDate();

    throw const AppAuthException(
      AuthFailure(
        AuthFailureCode.invalidProfile,
        'Your account profile has invalid date information. Please contact an administrator.',
      ),
    );
  }

  static String? _optionalString(Map<String, Object?> data, String field) {
    final value = data[field];
    if (value == null) return null;
    return value is String && value.trim().isNotEmpty ? value : null;
  }
}

enum AuthStatus {
  loading,
  signedOut,
  authenticated,
  invalidProfile,
  disabledAccount,
  error,
}

class AuthState {
  const AuthState({required this.status, this.user, this.failure});

  const AuthState.loading() : this(status: AuthStatus.loading);

  const AuthState.signedOut() : this(status: AuthStatus.signedOut);

  const AuthState.authenticated(AppUser user)
    : this(status: AuthStatus.authenticated, user: user);

  const AuthState.invalidProfile(AuthFailure failure)
    : this(status: AuthStatus.invalidProfile, failure: failure);

  const AuthState.disabledAccount(AuthFailure failure)
    : this(status: AuthStatus.disabledAccount, failure: failure);

  const AuthState.error(AuthFailure failure)
    : this(status: AuthStatus.error, failure: failure);

  final AuthStatus status;
  final AppUser? user;
  final AuthFailure? failure;
}
