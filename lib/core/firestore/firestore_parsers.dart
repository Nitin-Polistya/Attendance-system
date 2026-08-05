import 'package:cloud_firestore/cloud_firestore.dart';

import 'schema_exception.dart';

typedef EnumValueParser<T> = T? Function(String value);

class FirestoreParsers {
  const FirestoreParsers._();

  static String requiredString(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw _error(collection, documentId, field, 'expected a non-empty string');
  }

  static String? optionalString(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value == null) return null;
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw _error(collection, documentId, field, 'expected a string or null');
  }

  static String legacyString(
    Map<String, Object?> data,
    String field, {
    String? alias,
    required String collection,
    required String documentId,
  }) {
    final value = data[field] ?? (alias == null ? null : data[alias]);
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw _error(collection, documentId, field, 'expected a non-empty string');
  }

  static bool requiredBool(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value is bool) return value;
    throw _error(collection, documentId, field, 'expected a boolean');
  }

  static int requiredInt(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value is int) return value;
    throw _error(collection, documentId, field, 'expected an integer');
  }

  static int? optionalInt(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value == null) return null;
    if (value is int) return value;
    throw _error(collection, documentId, field, 'expected an integer or null');
  }

  static Timestamp requiredTimestamp(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value is Timestamp) return value;
    throw _error(
      collection,
      documentId,
      field,
      'expected a Firestore Timestamp',
    );
  }

  static Timestamp? optionalTimestamp(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value == null) return null;
    if (value is Timestamp) return value;
    throw _error(
      collection,
      documentId,
      field,
      'expected a Firestore Timestamp or null',
    );
  }

  static List<String> requiredStringList(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value is List && value.every((item) => item is String)) {
      final values = value.cast<String>().map((item) => item.trim()).toList();
      if (values.every((item) => item.isNotEmpty)) return values;
    }
    throw _error(collection, documentId, field, 'expected a list of strings');
  }

  static List<int> requiredIntList(
    Map<String, Object?> data,
    String field, {
    required String collection,
    required String documentId,
  }) {
    final value = data[field];
    if (value is List && value.every((item) => item is int)) {
      return value.cast<int>();
    }
    throw _error(collection, documentId, field, 'expected a list of integers');
  }

  static T requiredEnum<T>(
    Map<String, Object?> data,
    String field, {
    String? alias,
    required String collection,
    required String documentId,
    required EnumValueParser<T> parse,
  }) {
    final value = data[field] ?? (alias == null ? null : data[alias]);
    if (value is String) {
      final parsed = parse(value.trim().toLowerCase());
      if (parsed != null) return parsed;
    }
    throw _error(
      collection,
      documentId,
      field,
      'contains an invalid enum value',
    );
  }

  static String requiredDocumentId(
    String? documentId, {
    required String collection,
  }) {
    if (documentId != null && documentId.trim().isNotEmpty) {
      return documentId.trim();
    }
    throw _error(
      collection,
      '<missing>',
      'documentId',
      'expected a document ID',
    );
  }

  static int legacyInt(
    Map<String, Object?> data,
    String field, {
    String? alias,
    required String collection,
    required String documentId,
  }) {
    final value = data[field] ?? (alias == null ? null : data[alias]);
    if (value is int) return value;
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
    throw _error(
      collection,
      documentId,
      field,
      'expected an integer or a numeric legacy string',
    );
  }

  static Timestamp legacyTimestamp(
    Map<String, Object?> data,
    String field, {
    String? alias,
    required String collection,
    required String documentId,
  }) {
    final value = data[field] ?? (alias == null ? null : data[alias]);
    if (value is Timestamp) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return Timestamp.fromDate(parsed);
    }
    throw _error(
      collection,
      documentId,
      field,
      'expected a Timestamp or a valid legacy ISO date string',
    );
  }

  static List<String> legacyStringList(
    Map<String, Object?> data,
    String field, {
    String? alias,
    required String collection,
    required String documentId,
  }) {
    final value = data[field] ?? (alias == null ? null : data[alias]);
    if (value is List && value.every((item) => item is String)) {
      final values = value.cast<String>().map((item) => item.trim()).toList();
      if (values.every((item) => item.isNotEmpty)) return values;
    }
    throw _error(collection, documentId, field, 'expected a list of strings');
  }

  static List<int> legacyIntList(
    Map<String, Object?> data,
    String field, {
    String? alias,
    required String collection,
    required String documentId,
  }) {
    final value = data[field] ?? (alias == null ? null : data[alias]);
    if (value is List) {
      final parsed = <int>[];
      for (final item in value) {
        if (item is int) {
          parsed.add(item);
        } else if (item is String) {
          final number = int.tryParse(item.trim());
          if (number != null) {
            parsed.add(number);
            continue;
          }
        }
        throw _error(
          collection,
          documentId,
          field,
          'contains a non-integer value',
        );
      }
      return parsed;
    }
    throw _error(collection, documentId, field, 'expected a list of integers');
  }

  static SchemaException _error(
    String collection,
    String documentId,
    String field,
    String message,
  ) {
    return SchemaException(
      collection: collection,
      documentId: documentId,
      field: field,
      message: message,
    );
  }
}
