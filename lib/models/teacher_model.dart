import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

class TeacherModel {
  TeacherModel({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    required List<String> branchIds,
    List<String>? subjectIds,
    List<String>? subjects,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.uid,
    String? teacherCode,
  }) : branchIds = List.unmodifiable(branchIds),
       subjectIds = List.unmodifiable(subjectIds ?? subjects ?? const []),
       teacherCode = (teacherCode ?? id).trim();

  final String id;
  final String? uid;
  final String teacherCode;
  final String name;
  final String email;
  final String phone;
  final List<String> branchIds;
  final List<String> subjectIds;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  /// Compatibility getter for the legacy field name.
  List<String> get subjects => subjectIds;

  factory TeacherModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data();
    if (data is! Map) {
      throw SchemaException(
        collection: 'teachers',
        documentId: doc.id,
        field: '<document>',
        message: 'expected a map document',
      );
    }
    return TeacherModel.fromLegacyMap(
      Map<String, Object?>.from(data),
      documentId: doc.id,
    );
  }

  factory TeacherModel.fromCanonicalMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'teachers',
    );
    return TeacherModel(
      id: id,
      uid: FirestoreParsers.requiredString(
        data,
        'uid',
        collection: 'teachers',
        documentId: id,
      ),
      teacherCode: FirestoreParsers.requiredString(
        data,
        'teacherCode',
        collection: 'teachers',
        documentId: id,
      ),
      name: FirestoreParsers.requiredString(
        data,
        'name',
        collection: 'teachers',
        documentId: id,
      ),
      email:
          FirestoreParsers.optionalString(
            data,
            'email',
            collection: 'teachers',
            documentId: id,
          ) ??
          '',
      phone:
          FirestoreParsers.optionalString(
            data,
            'phone',
            collection: 'teachers',
            documentId: id,
          ) ??
          '',
      branchIds: FirestoreParsers.requiredStringList(
        data,
        'branchIds',
        collection: 'teachers',
        documentId: id,
      ),
      subjectIds: FirestoreParsers.requiredStringList(
        data,
        'subjectIds',
        collection: 'teachers',
        documentId: id,
      ),
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'teachers',
        documentId: id,
      ),
      createdAt: FirestoreParsers.requiredTimestamp(
        data,
        'createdAt',
        collection: 'teachers',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.requiredTimestamp(
        data,
        'updatedAt',
        collection: 'teachers',
        documentId: id,
      ),
    );
  }

  factory TeacherModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'teachers',
    );
    return TeacherModel(
      id: id,
      uid: FirestoreParsers.optionalString(
        data,
        'uid',
        collection: 'teachers',
        documentId: id,
      ),
      teacherCode: FirestoreParsers.legacyString(
        data,
        'teacherCode',
        alias: 'id',
        collection: 'teachers',
        documentId: id,
      ),
      name: FirestoreParsers.requiredString(
        data,
        'name',
        collection: 'teachers',
        documentId: id,
      ),
      email:
          FirestoreParsers.optionalString(
            data,
            'email',
            collection: 'teachers',
            documentId: id,
          ) ??
          '',
      phone:
          FirestoreParsers.optionalString(
            data,
            'phone',
            collection: 'teachers',
            documentId: id,
          ) ??
          '',
      branchIds: FirestoreParsers.legacyStringList(
        data,
        'branchIds',
        collection: 'teachers',
        documentId: id,
      ),
      subjectIds: FirestoreParsers.legacyStringList(
        data,
        'subjectIds',
        alias: 'subjects',
        collection: 'teachers',
        documentId: id,
      ),
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'teachers',
        documentId: id,
      ),
      createdAt: FirestoreParsers.optionalTimestamp(
        data,
        'createdAt',
        collection: 'teachers',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.optionalTimestamp(
        data,
        'updatedAt',
        collection: 'teachers',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    if (uid == null || uid!.trim().isEmpty) {
      throw SchemaException(
        collection: 'teachers',
        documentId: documentId,
        field: 'uid',
        message: 'canonical teacher serialization requires a UID',
      );
    }
    if (createdAt == null || updatedAt == null) {
      throw SchemaException(
        collection: 'teachers',
        documentId: documentId,
        field: createdAt == null ? 'createdAt' : 'updatedAt',
        message: 'canonical teacher serialization requires timestamps',
      );
    }
    return {
      'uid': uid,
      'teacherCode': teacherCode,
      'name': name,
      if (email.isNotEmpty) 'email': email,
      if (phone.isNotEmpty) 'phone': phone,
      'branchIds': branchIds,
      'subjectIds': subjectIds,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toMap() => toFirestore();

  TeacherModel copyWith({
    String? id,
    String? uid,
    String? teacherCode,
    String? name,
    String? email,
    String? phone,
    List<String>? branchIds,
    List<String>? subjectIds,
    bool? isActive,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return TeacherModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      teacherCode: teacherCode ?? this.teacherCode,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      branchIds: branchIds ?? this.branchIds,
      subjectIds: subjectIds ?? this.subjectIds,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TeacherModel &&
      other.id == id &&
      other.uid == uid &&
      other.teacherCode == teacherCode &&
      other.name == name &&
      other.email == email &&
      other.phone == phone &&
      _listEquals(other.branchIds, branchIds) &&
      _listEquals(other.subjectIds, subjectIds) &&
      other.isActive == isActive &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    uid,
    teacherCode,
    name,
    email,
    phone,
    Object.hashAll(branchIds),
    Object.hashAll(subjectIds),
    isActive,
    createdAt,
    updatedAt,
  );
}

bool _listEquals(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}
