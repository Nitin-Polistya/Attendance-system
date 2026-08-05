import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

class StudentModel {
  StudentModel({
    required this.id,
    required this.name,
    String? rollNumber,
    String? rollNo,
    required this.branchId,
    required this.semester,
    this.email = '',
    this.phone = '',
    this.uid,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    String? rollNumberNormalized,
  }) : rollNumber = (rollNumber ?? rollNo ?? '').trim(),
       rollNumberNormalized =
           (rollNumberNormalized ?? rollNumber ?? rollNo ?? '')
               .trim()
               .toUpperCase();

  final String id;
  final String? uid;
  final String name;
  final String rollNumber;
  final String rollNumberNormalized;
  final String branchId;
  final int semester;
  final String email;
  final String phone;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  /// Compatibility getter for screens and legacy fixtures.
  String get rollNo => rollNumber;

  factory StudentModel.fromFirestore({
    required String documentId,
    required Map<String, Object?> data,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'students',
    );
    return StudentModel(
      id: id,
      uid: FirestoreParsers.requiredString(
        data,
        'uid',
        collection: 'students',
        documentId: id,
      ),
      name: FirestoreParsers.requiredString(
        data,
        'name',
        collection: 'students',
        documentId: id,
      ),
      rollNumber: FirestoreParsers.requiredString(
        data,
        'rollNumber',
        collection: 'students',
        documentId: id,
      ),
      rollNumberNormalized: FirestoreParsers.requiredString(
        data,
        'rollNumberNormalized',
        collection: 'students',
        documentId: id,
      ),
      branchId: FirestoreParsers.requiredString(
        data,
        'branchId',
        collection: 'students',
        documentId: id,
      ),
      semester: FirestoreParsers.requiredInt(
        data,
        'semester',
        collection: 'students',
        documentId: id,
      ),
      email:
          FirestoreParsers.optionalString(
            data,
            'email',
            collection: 'students',
            documentId: id,
          ) ??
          '',
      phone:
          FirestoreParsers.optionalString(
            data,
            'phone',
            collection: 'students',
            documentId: id,
          ) ??
          '',
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'students',
        documentId: id,
      ),
      createdAt: FirestoreParsers.requiredTimestamp(
        data,
        'createdAt',
        collection: 'students',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.requiredTimestamp(
        data,
        'updatedAt',
        collection: 'students',
        documentId: id,
      ),
    );
  }

  factory StudentModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'students',
    );
    return StudentModel(
      id: id,
      uid: FirestoreParsers.optionalString(
        data,
        'uid',
        collection: 'students',
        documentId: id,
      ),
      name: FirestoreParsers.requiredString(
        data,
        'name',
        collection: 'students',
        documentId: id,
      ),
      rollNumber: FirestoreParsers.legacyString(
        data,
        'rollNumber',
        alias: 'rollNo',
        collection: 'students',
        documentId: id,
      ),
      rollNumberNormalized: FirestoreParsers.optionalString(
        data,
        'rollNumberNormalized',
        collection: 'students',
        documentId: id,
      ),
      branchId: FirestoreParsers.legacyString(
        data,
        'branchId',
        alias: 'branch',
        collection: 'students',
        documentId: id,
      ),
      semester: FirestoreParsers.legacyInt(
        data,
        'semester',
        collection: 'students',
        documentId: id,
      ),
      email:
          FirestoreParsers.optionalString(
            data,
            'email',
            collection: 'students',
            documentId: id,
          ) ??
          '',
      phone:
          FirestoreParsers.optionalString(
            data,
            'phone',
            collection: 'students',
            documentId: id,
          ) ??
          '',
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'students',
        documentId: id,
      ),
      createdAt: FirestoreParsers.optionalTimestamp(
        data,
        'createdAt',
        collection: 'students',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.optionalTimestamp(
        data,
        'updatedAt',
        collection: 'students',
        documentId: id,
      ),
    );
  }

  factory StudentModel.fromMap(Map<String, dynamic> map, [String? documentId]) {
    return StudentModel.fromLegacyMap(
      Map<String, Object?>.from(map),
      documentId: documentId ?? map['id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    final uidValue = uid;
    if (uidValue == null || uidValue.trim().isEmpty) {
      throw SchemaException(
        collection: 'students',
        documentId: documentId,
        field: 'uid',
        message: 'canonical student serialization requires a UID',
      );
    }
    if (createdAt == null || updatedAt == null) {
      throw SchemaException(
        collection: 'students',
        documentId: documentId,
        field: createdAt == null ? 'createdAt' : 'updatedAt',
        message: 'canonical student serialization requires timestamps',
      );
    }
    return {
      'uid': uidValue,
      'name': name,
      'rollNumber': rollNumber,
      'rollNumberNormalized': rollNumberNormalized,
      if (email.isNotEmpty) 'email': email,
      if (phone.isNotEmpty) 'phone': phone,
      'branchId': branchId,
      'semester': semester,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toMap() => toFirestore();

  StudentModel copyWith({
    String? id,
    String? uid,
    String? name,
    String? rollNumber,
    String? branchId,
    int? semester,
    String? email,
    String? phone,
    bool? isActive,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return StudentModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      rollNumber: rollNumber ?? this.rollNumber,
      branchId: branchId ?? this.branchId,
      semester: semester ?? this.semester,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is StudentModel &&
      other.id == id &&
      other.uid == uid &&
      other.name == name &&
      other.rollNumber == rollNumber &&
      other.rollNumberNormalized == rollNumberNormalized &&
      other.branchId == branchId &&
      other.semester == semester &&
      other.email == email &&
      other.phone == phone &&
      other.isActive == isActive &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    uid,
    name,
    rollNumber,
    rollNumberNormalized,
    branchId,
    semester,
    email,
    phone,
    isActive,
    createdAt,
    updatedAt,
  );
}
