import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

class TimetableModel {
  TimetableModel({
    required this.id,
    required this.branchId,
    required this.semester,
    required this.day,
    int? periodNumber,
    int? period,
    required this.subjectId,
    this.subjectCode = '',
    this.subjectName = '',
    required this.teacherId,
    this.teacherName = '',
    this.lectureType = '',
    this.room = '',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  }) : periodNumber = periodNumber ?? period ?? _missingPeriod();

  final String id;
  final String branchId;
  final int semester;
  final String day;
  final int periodNumber;
  final String subjectId;
  final String subjectCode;
  final String subjectName;
  final String teacherId;
  final String teacherName;
  final String lectureType;
  final String room;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  /// Compatibility getter for the legacy field name.
  int get period => periodNumber;

  String get weekday => day;
  String get conflictKey =>
      '${branchId.trim()}|$semester|${day.trim().toLowerCase()}|$periodNumber';

  factory TimetableModel.fromMap(
    Map<String, dynamic> map, [
    String? documentId,
  ]) {
    return TimetableModel.fromLegacyMap(
      Map<String, Object?>.from(map),
      documentId: documentId ?? map['id']?.toString() ?? '',
    );
  }

  factory TimetableModel.fromCanonicalMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'timetableSlots',
    );
    return TimetableModel(
      id: id,
      branchId: FirestoreParsers.requiredString(
        data,
        'branchId',
        collection: 'timetableSlots',
        documentId: id,
      ),
      semester: FirestoreParsers.requiredInt(
        data,
        'semester',
        collection: 'timetableSlots',
        documentId: id,
      ),
      day: FirestoreParsers.requiredString(
        data,
        'weekday',
        collection: 'timetableSlots',
        documentId: id,
      ),
      periodNumber: FirestoreParsers.requiredInt(
        data,
        'periodNumber',
        collection: 'timetableSlots',
        documentId: id,
      ),
      subjectId: FirestoreParsers.requiredString(
        data,
        'subjectId',
        collection: 'timetableSlots',
        documentId: id,
      ),
      teacherId: FirestoreParsers.requiredString(
        data,
        'teacherId',
        collection: 'timetableSlots',
        documentId: id,
      ),
      lectureType:
          FirestoreParsers.optionalString(
            data,
            'lectureType',
            collection: 'timetableSlots',
            documentId: id,
          ) ??
          '',
      room:
          FirestoreParsers.optionalString(
            data,
            'room',
            collection: 'timetableSlots',
            documentId: id,
          ) ??
          '',
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'timetableSlots',
        documentId: id,
      ),
      createdAt: FirestoreParsers.requiredTimestamp(
        data,
        'createdAt',
        collection: 'timetableSlots',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.requiredTimestamp(
        data,
        'updatedAt',
        collection: 'timetableSlots',
        documentId: id,
      ),
    );
  }

  factory TimetableModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'timetable',
    );
    return TimetableModel(
      id: id,
      branchId: FirestoreParsers.requiredString(
        data,
        'branchId',
        collection: 'timetable',
        documentId: id,
      ),
      semester: FirestoreParsers.legacyInt(
        data,
        'semester',
        collection: 'timetable',
        documentId: id,
      ),
      day: FirestoreParsers.legacyString(
        data,
        'weekday',
        alias: 'day',
        collection: 'timetable',
        documentId: id,
      ),
      periodNumber: FirestoreParsers.legacyInt(
        data,
        'periodNumber',
        alias: 'period',
        collection: 'timetable',
        documentId: id,
      ),
      subjectId: FirestoreParsers.requiredString(
        data,
        'subjectId',
        collection: 'timetable',
        documentId: id,
      ),
      subjectCode:
          FirestoreParsers.optionalString(
            data,
            'subjectCode',
            collection: 'timetable',
            documentId: id,
          ) ??
          '',
      subjectName:
          FirestoreParsers.optionalString(
            data,
            'subjectName',
            collection: 'timetable',
            documentId: id,
          ) ??
          '',
      teacherId: FirestoreParsers.requiredString(
        data,
        'teacherId',
        collection: 'timetable',
        documentId: id,
      ),
      teacherName:
          FirestoreParsers.optionalString(
            data,
            'teacherName',
            collection: 'timetable',
            documentId: id,
          ) ??
          '',
      lectureType:
          FirestoreParsers.optionalString(
            data,
            'lectureType',
            collection: 'timetable',
            documentId: id,
          ) ??
          '',
      room:
          FirestoreParsers.optionalString(
            data,
            'room',
            collection: 'timetable',
            documentId: id,
          ) ??
          '',
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'timetable',
        documentId: id,
      ),
      createdAt: FirestoreParsers.optionalTimestamp(
        data,
        'createdAt',
        collection: 'timetable',
        documentId: id,
      ),
      updatedAt: FirestoreParsers.optionalTimestamp(
        data,
        'updatedAt',
        collection: 'timetable',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    if (createdAt == null || updatedAt == null) {
      throw SchemaException(
        collection: 'timetableSlots',
        documentId: documentId,
        field: createdAt == null ? 'createdAt' : 'updatedAt',
        message: 'canonical timetable serialization requires timestamps',
      );
    }
    return {
      'branchId': branchId,
      'semester': semester,
      'weekday': day.trim(),
      'periodNumber': periodNumber,
      'subjectId': subjectId,
      'teacherId': teacherId,
      'isActive': isActive,
      'conflictKey': conflictKey,
      if (lectureType.isNotEmpty) 'lectureType': lectureType,
      if (room.isNotEmpty) 'room': room,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toMap() => toFirestore();

  TimetableModel copyWith({
    String? id,
    String? branchId,
    int? semester,
    String? day,
    int? periodNumber,
    String? subjectId,
    String? subjectCode,
    String? subjectName,
    String? teacherId,
    String? teacherName,
    String? lectureType,
    String? room,
    bool? isActive,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return TimetableModel(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      semester: semester ?? this.semester,
      day: day ?? this.day,
      periodNumber: periodNumber ?? this.periodNumber,
      subjectId: subjectId ?? this.subjectId,
      subjectCode: subjectCode ?? this.subjectCode,
      subjectName: subjectName ?? this.subjectName,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      lectureType: lectureType ?? this.lectureType,
      room: room ?? this.room,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

int _missingPeriod() {
  throw SchemaException(
    collection: 'timetableSlots',
    documentId: '<missing>',
    field: 'periodNumber',
    message: 'a timetable period is required',
  );
}
