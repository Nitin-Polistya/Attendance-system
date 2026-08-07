import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/schema_exception.dart';

abstract class BranchFailure implements Exception {
  const BranchFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class BranchValidationFailure extends BranchFailure {
  const BranchValidationFailure(super.message);
}

class BranchAlreadyExistsFailure extends BranchFailure {
  const BranchAlreadyExistsFailure([
    super.message = 'A branch with this code already exists.',
  ]);
}

class BranchNotFoundFailure extends BranchFailure {
  const BranchNotFoundFailure([
    super.message = 'The requested branch could not be found.',
  ]);
}

class BranchPermissionFailure extends BranchFailure {
  const BranchPermissionFailure([
    super.message =
        'You do not have permission to manage branches with this account.',
  ]);
}

class BranchDataFailure extends BranchFailure {
  const BranchDataFailure({
    required this.collection,
    required this.documentId,
    required this.field,
    String message =
        'A branch record is invalid. Contact an administrator before continuing.',
  }) : super(message);

  final String collection;
  final String documentId;
  final String field;
}

class BranchUnavailableFailure extends BranchFailure {
  const BranchUnavailableFailure([
    super.message = 'Branches are temporarily unavailable. Please try again.',
  ]);
}

class BranchFailureMapper {
  const BranchFailureMapper._();

  static BranchFailure fromError(Object error) {
    if (error is BranchFailure) return error;

    if (error is SchemaException) {
      return BranchDataFailure(
        collection: error.collection,
        documentId: error.documentId,
        field: error.field,
      );
    }

    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' ||
        'unauthenticated' => const BranchPermissionFailure(),
        'not-found' => const BranchNotFoundFailure(),
        'already-exists' => const BranchAlreadyExistsFailure(),
        'unavailable' ||
        'deadline-exceeded' ||
        'aborted' ||
        'failed-precondition' ||
        'network-request-failed' => const BranchUnavailableFailure(),
        _ => const BranchUnavailableFailure(),
      };
    }

    return const BranchUnavailableFailure();
  }
}

class BranchValidation {
  const BranchValidation._();

  static final RegExp _normalizedCodePattern = RegExp(
    r'^[A-Z0-9][A-Z0-9._-]{1,31}$',
  );

  static String normalizeCode(String value) {
    final normalized = value.trim().toUpperCase();
    final message = codeMessage(value);
    if (message != null) throw BranchValidationFailure(message);
    return normalized;
  }

  static String normalizeName(String value) {
    final name = value.trim();
    final message = nameMessage(value);
    if (message != null) throw BranchValidationFailure(message);
    return name;
  }

  static void validateDisplayOrder(int value) {
    if (value < 0) {
      throw const BranchValidationFailure(
        'Display order must be zero or greater.',
      );
    }
  }

  static String? codeMessage(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized.isEmpty) return 'Branch code is required.';
    if (normalized.length < 2) {
      return 'Branch code must be at least 2 characters.';
    }
    if (normalized.length > 32) {
      return 'Branch code must be at most 32 characters.';
    }
    if (!_normalizedCodePattern.hasMatch(normalized)) {
      return 'Branch code may contain letters, numbers, dot, underscore, and hyphen only.';
    }
    return null;
  }

  static String? nameMessage(String value) {
    final name = value.trim();
    if (name.isEmpty) return 'Branch name is required.';
    if (name.length > 120) return 'Branch name must be at most 120 characters.';
    return null;
  }
}
