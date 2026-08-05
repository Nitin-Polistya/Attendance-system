import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

class SubjectModel {
  SubjectModel({
    required this.id,
    required this.subjectCode,
    required this.subjectName,
    required this.branchId,
    required this.semester,
    this.teacherId = '',
    this.teacherName = '',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String subjectCode;
  final String subjectName;
  final String branchId;
  final int semester;
  final String teacherId;
  final String teacherName;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  String get code => subjectCode;
  String get codeNormalized => subjectCode.trim().toUpperCase();
  String get uniquenessKey => '${branchId.trim()}|$semester|$codeNormalized';

  factory SubjectModel.fromMap(Map<String, dynamic> map, [String? documentId]) {
    return SubjectModel.fromLegacyMap(
      Map<String, Object?>.from(map),
      documentId: documentId ?? map['id']?.toString() ?? '',
    );
  }

  factory SubjectModel.fromCanonicalMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'subjects',
    );
    return SubjectModel(
      id: id,
      subjectCode: FirestoreParsers.requiredString(
        data,
        'code',
        collection: 'subjects',
        documentId: id,
      ),
      subjectName: FirestoreParsers.requiredString(
        data,
        'name',
        collection: 'subjects',
        documentId: id,
      ),
      branchId: FirestoreParsers.requiredString(
        data,
        'branchId',
        collection: 'subjects',
        documentId: id,
      ),
      semester: FirestoreParsers.requiredInt(
        data,
        'semester',
        collection: 'subjects',
        documentId: id,
      ),
      teacherId:
          FirestoreParsers.optionalString(
            data,
            'teacherId',
            collection: 'subjects',
            documentId: id,
          ) ??
          '',
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'subjects',
        documentId: id,
      ),
      createdAt: FirestoreParsers.requiredTimestamp(
        data,
        'createdAt',
        collection: 'subjects',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.requiredTimestamp(
        data,
        'updatedAt',
        collection: 'subjects',
        documentId: id,
      ),
    );
  }

  factory SubjectModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'subjects',
    );
    return SubjectModel(
      id: id,
      subjectCode: FirestoreParsers.legacyString(
        data,
        'code',
        alias: 'subjectCode',
        collection: 'subjects',
        documentId: id,
      ),
      subjectName: FirestoreParsers.legacyString(
        data,
        'name',
        alias: 'subjectName',
        collection: 'subjects',
        documentId: id,
      ),
      branchId: FirestoreParsers.requiredString(
        data,
        'branchId',
        collection: 'subjects',
        documentId: id,
      ),
      semester: FirestoreParsers.legacyInt(
        data,
        'semester',
        collection: 'subjects',
        documentId: id,
      ),
      teacherId:
          FirestoreParsers.optionalString(
            data,
            'teacherId',
            collection: 'subjects',
            documentId: id,
          ) ??
          '',
      teacherName:
          FirestoreParsers.optionalString(
            data,
            'teacherName',
            collection: 'subjects',
            documentId: id,
          ) ??
          '',
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'subjects',
        documentId: id,
      ),
      createdAt: FirestoreParsers.optionalTimestamp(
        data,
        'createdAt',
        collection: 'subjects',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.optionalTimestamp(
        data,
        'updatedAt',
        collection: 'subjects',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    if (createdAt == null || updatedAt == null) {
      throw SchemaException(
        collection: 'subjects',
        documentId: documentId,
        field: createdAt == null ? 'createdAt' : 'updatedAt',
        message: 'canonical subject serialization requires timestamps',
      );
    }
    return {
      'code': subjectCode.trim(),
      'codeNormalized': codeNormalized,
      'name': subjectName.trim(),
      'branchId': branchId,
      'semester': semester,
      if (teacherId.isNotEmpty) 'teacherId': teacherId,
      'isActive': isActive,
      'uniquenessKey': uniquenessKey,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toMap() => toFirestore();

  SubjectModel copyWith({
    String? id,
    String? subjectCode,
    String? subjectName,
    String? branchId,
    int? semester,
    String? teacherId,
    String? teacherName,
    bool? isActive,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return SubjectModel(
      id: id ?? this.id,
      subjectCode: subjectCode ?? this.subjectCode,
      subjectName: subjectName ?? this.subjectName,
      branchId: branchId ?? this.branchId,
      semester: semester ?? this.semester,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SubjectModel &&
      other.id == id &&
      other.subjectCode == subjectCode &&
      other.subjectName == subjectName &&
      other.branchId == branchId &&
      other.semester == semester &&
      other.teacherId == teacherId &&
      other.teacherName == teacherName &&
      other.isActive == isActive &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    subjectCode,
    subjectName,
    branchId,
    semester,
    teacherId,
    teacherName,
    isActive,
    createdAt,
    updatedAt,
  );
}
