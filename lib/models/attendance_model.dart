import 'package:cloud_firestore/cloud_firestore.dart';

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
      isPresent: map['isPresent'] ?? false,
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      markedBy: map['markedBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isPresent': isPresent,
      'timestamp': FieldValue.serverTimestamp(),
      'markedBy': markedBy,
    };
  }
}
