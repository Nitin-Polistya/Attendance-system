import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';

@Deprecated('Use AttendanceEntryModel with AttendanceStatus instead.')
class AttendanceModel {
  final String studentId;
  final bool isPresent;
  final DateTime timestamp;
  final String markedBy;

  AttendanceModel({
    required this.studentId,
    required this.isPresent,
    required this.timestamp,
    required this.markedBy,
  });

  factory AttendanceModel.fromMap(Map<String, dynamic> map, String id) {
    return AttendanceModel(
      studentId: id,
      isPresent: FirestoreParsers.requiredBool(
        Map<String, Object?>.from(map),
        'isPresent',
        collection: 'legacy attendance entry',
        documentId: id,
      ),
      timestamp: FirestoreParsers.requiredTimestamp(
        Map<String, Object?>.from(map),
        'timestamp',
        collection: 'legacy attendance entry',
        documentId: id,
      ).toDate(),
      markedBy: FirestoreParsers.requiredString(
        Map<String, Object?>.from(map),
        'markedBy',
        collection: 'legacy attendance entry',
        documentId: id,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    if (markedBy.trim().isEmpty) {
      throw StateError('legacy attendance serialization requires markedBy');
    }
    return {
      'isPresent': isPresent,
      'timestamp': FieldValue.serverTimestamp(),
      'markedBy': markedBy,
    };
  }
}
