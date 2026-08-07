import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

class BranchModel {
  const BranchModel({
    required this.id,
    required this.branchName,
    required this.branchCode,
    required this.isActive,
    required this.displayOrder,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String branchName;
  final String branchCode;
  final bool isActive;
  final int displayOrder;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  String get name => branchName;
  String get code => branchCode;
  String get codeNormalized => branchCode.trim().toUpperCase();

  static String normalizeCode(String value) => value.trim().toUpperCase();

  factory BranchModel.fromMap(Map<String, dynamic> map, String docId) {
    return BranchModel.fromLegacyMap(
      Map<String, Object?>.from(map),
      documentId: docId,
    );
  }

  factory BranchModel.fromCanonicalMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'branches',
    );
    final code = FirestoreParsers.requiredString(
      data,
      'code',
      collection: 'branches',
      documentId: id,
    );
    final normalizedCode = FirestoreParsers.requiredString(
      data,
      'codeNormalized',
      collection: 'branches',
      documentId: id,
    );
    if (code != normalizedCode || !_isValidNormalizedCode(normalizedCode)) {
      throw SchemaException(
        collection: 'branches',
        documentId: id,
        field: 'code',
        message: 'must equal its uppercase normalized value',
      );
    }

    final displayOrder = FirestoreParsers.requiredInt(
      data,
      'displayOrder',
      collection: 'branches',
      documentId: id,
    );
    if (displayOrder < 0) {
      throw SchemaException(
        collection: 'branches',
        documentId: id,
        field: 'displayOrder',
        message: 'must be zero or greater',
      );
    }

    return BranchModel(
      id: id,
      branchName: FirestoreParsers.requiredString(
        data,
        'name',
        collection: 'branches',
        documentId: id,
      ),
      branchCode: FirestoreParsers.requiredString(
        data,
        'code',
        collection: 'branches',
        documentId: id,
      ),
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'branches',
        documentId: id,
      ),
      displayOrder: displayOrder,
      createdAt: FirestoreParsers.requiredTimestamp(
        data,
        'createdAt',
        collection: 'branches',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.requiredTimestamp(
        data,
        'updatedAt',
        collection: 'branches',
        documentId: id,
      ),
    );
  }

  factory BranchModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'branches',
    );
    return BranchModel(
      id: id,
      branchName: FirestoreParsers.legacyString(
        data,
        'name',
        alias: 'branchName',
        collection: 'branches',
        documentId: id,
      ),
      branchCode: FirestoreParsers.legacyString(
        data,
        'code',
        alias: 'branchCode',
        collection: 'branches',
        documentId: id,
      ),
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'branches',
        documentId: id,
      ),
      displayOrder: FirestoreParsers.requiredInt(
        data,
        'displayOrder',
        collection: 'branches',
        documentId: id,
      ),
      createdAt: FirestoreParsers.optionalTimestamp(
        data,
        'createdAt',
        collection: 'branches',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.optionalTimestamp(
        data,
        'updatedAt',
        collection: 'branches',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    if (createdAt == null || updatedAt == null) {
      throw SchemaException(
        collection: 'branches',
        documentId: documentId,
        field: createdAt == null ? 'createdAt' : 'updatedAt',
        message: 'canonical branch serialization requires timestamps',
      );
    }
    final createdAtValue = createdAt!;
    final updatedAtValue = updatedAt!;
    return canonicalData(
      documentId: documentId,
      code: branchCode,
      name: branchName,
      isActive: isActive,
      displayOrder: displayOrder,
      createdAt: createdAtValue,
      updatedAt: updatedAtValue,
    ).cast<String, dynamic>();
  }

  static Map<String, Object?> canonicalData({
    required String documentId,
    required String code,
    required String name,
    required bool isActive,
    required int displayOrder,
    required Object createdAt,
    required Object updatedAt,
  }) {
    final normalizedCode = normalizeCode(code);
    if (!_isValidNormalizedCode(normalizedCode)) {
      throw SchemaException(
        collection: 'branches',
        documentId: documentId,
        field: 'code',
        message: 'must contain 2 to 32 valid branch-code characters',
      );
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 120) {
      throw SchemaException(
        collection: 'branches',
        documentId: documentId,
        field: 'name',
        message: 'must be a non-empty name of at most 120 characters',
      );
    }
    if (displayOrder < 0) {
      throw SchemaException(
        collection: 'branches',
        documentId: documentId,
        field: 'displayOrder',
        message: 'must be zero or greater',
      );
    }
    return {
      'code': normalizedCode,
      'codeNormalized': normalizedCode,
      'name': trimmedName,
      'isActive': isActive,
      'displayOrder': displayOrder,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  static bool _isValidNormalizedCode(String value) =>
      RegExp(r'^[A-Z0-9][A-Z0-9._-]{1,31}$').hasMatch(value);

  Map<String, dynamic> toMap() => toFirestore();

  BranchModel copyWith({
    String? id,
    String? branchName,
    String? branchCode,
    bool? isActive,
    int? displayOrder,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return BranchModel(
      id: id ?? this.id,
      branchName: branchName ?? this.branchName,
      branchCode: branchCode ?? this.branchCode,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BranchModel &&
      other.id == id &&
      other.branchName == branchName &&
      other.branchCode == branchCode &&
      other.isActive == isActive &&
      other.displayOrder == displayOrder &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    branchName,
    branchCode,
    isActive,
    displayOrder,
    createdAt,
    updatedAt,
  );
}
