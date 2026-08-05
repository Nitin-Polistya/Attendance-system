import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

enum AttendanceStatus {
  present('present'),
  absent('absent'),
  late('late'),
  excused('excused');

  const AttendanceStatus(this.value);

  final String value;

  static AttendanceStatus? tryParse(String value) {
    for (final status in values) {
      if (status.value == value.toLowerCase()) return status;
    }
    return null;
  }
}

class AttendanceEntryModel {
  const AttendanceEntryModel({
    required this.studentId,
    required this.status,
    required this.markedAt,
    required this.markedByUid,
    this.correctionReason,
    this.originalStatus,
  });

  final String studentId;
  final AttendanceStatus status;
  final DateTime markedAt;
  final String markedByUid;
  final String? correctionReason;
  final AttendanceStatus? originalStatus;

  factory AttendanceEntryModel.fromFirestore({
    required String documentId,
    required Map<String, Object?> data,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'attendanceSessions/*/entries',
    );
    final studentId = FirestoreParsers.requiredString(
      data,
      'studentId',
      collection: 'attendanceSessions/*/entries',
      documentId: id,
    );
    if (studentId != id) {
      throw SchemaException(
        collection: 'attendanceSessions/*/entries',
        documentId: id,
        field: 'studentId',
        message: 'must match the entry document ID',
      );
    }
    return AttendanceEntryModel(
      studentId: studentId,
      status: FirestoreParsers.requiredEnum(
        data,
        'status',
        collection: 'attendanceSessions/*/entries',
        documentId: id,
        parse: AttendanceStatus.tryParse,
      ),
      markedAt: FirestoreParsers.requiredTimestamp(
        data,
        'markedAt',
        collection: 'attendanceSessions/*/entries',
        documentId: id,
      ).toDate(),
      markedByUid: FirestoreParsers.requiredString(
        data,
        'markedByUid',
        collection: 'attendanceSessions/*/entries',
        documentId: id,
      ),
      correctionReason: FirestoreParsers.optionalString(
        data,
        'correctionReason',
        collection: 'attendanceSessions/*/entries',
        documentId: id,
      ),
      originalStatus: _optionalStatus(data, id),
    );
  }

  factory AttendanceEntryModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'legacy attendance entry',
    );
    final isPresent = FirestoreParsers.requiredBool(
      data,
      'isPresent',
      collection: 'legacy attendance entry',
      documentId: id,
    );
    return AttendanceEntryModel(
      studentId: id,
      status: isPresent ? AttendanceStatus.present : AttendanceStatus.absent,
      markedAt: FirestoreParsers.legacyTimestamp(
        data,
        'markedAt',
        alias: 'timestamp',
        collection: 'legacy attendance entry',
        documentId: id,
      ).toDate(),
      markedByUid: FirestoreParsers.legacyString(
        data,
        'markedByUid',
        alias: 'markedBy',
        collection: 'legacy attendance entry',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toFirestore() {
    if (studentId.trim().isEmpty || markedByUid.trim().isEmpty) {
      throw SchemaException(
        collection: 'attendanceSessions/*/entries',
        documentId: studentId.isEmpty ? '<missing>' : studentId,
        field: studentId.isEmpty ? 'studentId' : 'markedByUid',
        message: 'canonical attendance entry serialization requires IDs',
      );
    }
    return {
      'studentId': studentId,
      'status': status.value,
      'markedAt': Timestamp.fromDate(markedAt),
      'markedByUid': markedByUid,
      if (correctionReason != null) 'correctionReason': correctionReason,
      if (originalStatus != null) 'originalStatus': originalStatus!.value,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is AttendanceEntryModel &&
      other.studentId == studentId &&
      other.status == status &&
      other.markedAt == markedAt &&
      other.markedByUid == markedByUid &&
      other.correctionReason == correctionReason &&
      other.originalStatus == originalStatus;

  @override
  int get hashCode => Object.hash(
    studentId,
    status,
    markedAt,
    markedByUid,
    correctionReason,
    originalStatus,
  );
}

AttendanceStatus? _optionalStatus(
  Map<String, Object?> data,
  String documentId,
) {
  final value = data['originalStatus'];
  if (value == null) return null;
  if (value is String) {
    final parsed = AttendanceStatus.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw SchemaException(
    collection: 'attendanceSessions/*/entries',
    documentId: documentId,
    field: 'originalStatus',
    message: 'contains an invalid attendance status',
  );
}
