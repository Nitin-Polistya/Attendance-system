import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

enum AttendanceSessionStatus {
  draft('draft'),
  submitted('submitted'),
  locked('locked');

  const AttendanceSessionStatus(this.value);

  final String value;

  static AttendanceSessionStatus? tryParse(String value) {
    for (final status in values) {
      if (status.value == value.toLowerCase()) return status;
    }
    return null;
  }
}

class AttendanceSessionModel {
  const AttendanceSessionModel({
    required this.id,
    required this.branchId,
    required this.semester,
    required this.subjectId,
    required this.teacherId,
    required this.timetableSlotId,
    required this.attendanceDate,
    required this.periodNumber,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.lectureType,
    this.submittedAt,
    this.submittedByUid,
  });

  final String id;
  final String branchId;
  final int semester;
  final String subjectId;
  final String teacherId;
  final String timetableSlotId;
  final DateTime attendanceDate;
  final int periodNumber;
  final String? lectureType;
  final AttendanceSessionStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? submittedAt;
  final String? submittedByUid;

  factory AttendanceSessionModel.fromFirestore({
    required String documentId,
    required Map<String, Object?> data,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'attendanceSessions',
    );
    return AttendanceSessionModel(
      id: id,
      branchId: _requiredId(data, 'branchId', id),
      semester: _requiredInt(data, 'semester', id),
      subjectId: _requiredId(data, 'subjectId', id),
      teacherId: _requiredId(data, 'teacherId', id),
      timetableSlotId: _requiredId(data, 'timetableSlotId', id),
      attendanceDate: FirestoreParsers.requiredTimestamp(
        data,
        'attendanceDate',
        collection: 'attendanceSessions',
        documentId: id,
      ).toDate(),
      periodNumber: _requiredInt(data, 'periodNumber', id),
      lectureType: FirestoreParsers.optionalString(
        data,
        'lectureType',
        collection: 'attendanceSessions',
        documentId: id,
      ),
      status: FirestoreParsers.requiredEnum(
        data,
        'status',
        collection: 'attendanceSessions',
        documentId: id,
        parse: AttendanceSessionStatus.tryParse,
      ),
      createdAt: _timestamp(data, 'createdAt', id).toDate(),
      updatedAt: _timestamp(data, 'updatedAt', id).toDate(),
      submittedAt: FirestoreParsers.optionalTimestamp(
        data,
        'submittedAt',
        collection: 'attendanceSessions',
        documentId: id,
      )?.toDate(),
      submittedByUid: FirestoreParsers.optionalString(
        data,
        'submittedByUid',
        collection: 'attendanceSessions',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    if (id.isEmpty ||
        branchId.isEmpty ||
        subjectId.isEmpty ||
        teacherId.isEmpty) {
      throw SchemaException(
        collection: 'attendanceSessions',
        documentId: documentId,
        field: id.isEmpty
            ? 'documentId'
            : (branchId.isEmpty
                  ? 'branchId'
                  : (subjectId.isEmpty ? 'subjectId' : 'teacherId')),
        message: 'canonical attendance session serialization requires IDs',
      );
    }
    return {
      'branchId': branchId,
      'semester': semester,
      'subjectId': subjectId,
      'teacherId': teacherId,
      'timetableSlotId': timetableSlotId,
      'attendanceDate': Timestamp.fromDate(attendanceDate),
      'periodNumber': periodNumber,
      if (lectureType != null) 'lectureType': lectureType,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      if (submittedAt != null) 'submittedAt': Timestamp.fromDate(submittedAt!),
      if (submittedByUid != null) 'submittedByUid': submittedByUid,
    };
  }
}

String _requiredId(
  Map<String, Object?> data,
  String field,
  String documentId,
) => FirestoreParsers.requiredString(
  data,
  field,
  collection: 'attendanceSessions',
  documentId: documentId,
);

int _requiredInt(Map<String, Object?> data, String field, String documentId) =>
    FirestoreParsers.requiredInt(
      data,
      field,
      collection: 'attendanceSessions',
      documentId: documentId,
    );

Timestamp _timestamp(
  Map<String, Object?> data,
  String field,
  String documentId,
) => FirestoreParsers.requiredTimestamp(
  data,
  field,
  collection: 'attendanceSessions',
  documentId: documentId,
);
