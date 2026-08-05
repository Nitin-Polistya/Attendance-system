import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';
import 'package:demo_app/models/timetable_model.dart';

class TimetableFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _timetableRef =>
      _firestore.collection('timetable');

  Stream<List<TimetableModel>> getTeacherTimetable([String? teacherId]) {
    Query<Map<String, dynamic>> query = _timetableRef;

    if (teacherId != null && teacherId.isNotEmpty) {
      query = query.where('teacherId', isEqualTo: teacherId);
    }

    query = query.where('isActive', isEqualTo: true);

    return query.snapshots().map(
      (snapshot) => snapshot.docs.map((doc) {
        return TimetableModel.fromLegacyMap(doc.data(), documentId: doc.id);
      }).toList(),
    );
  }

  Future<bool> hasTeacherConflict({
    required String teacherId,
    required String day,
    required int periodNumber,
    String? excludeDocId,
  }) async {
    final snapshot = await _timetableRef
        .where('teacherId', isEqualTo: teacherId)
        .where('day', isEqualTo: day)
        .where('periodNumber', isEqualTo: periodNumber)
        .get();

    return snapshot.docs.any((doc) => doc.id != excludeDocId);
  }

  Future<bool> hasClassConflict({
    required String branchId,
    required String semester,
    required String day,
    required int periodNumber,
    String? excludeDocId,
  }) async {
    final semesterNumber = _parseSemester(semester);
    final snapshot = await _timetableRef
        .where('branchId', isEqualTo: branchId)
        .where('semester', isEqualTo: semesterNumber)
        .where('day', isEqualTo: day)
        .where('periodNumber', isEqualTo: periodNumber)
        .get();

    return snapshot.docs.any((doc) => doc.id != excludeDocId);
  }

  Future<void> addTimetableEntry({
    required String branchId,
    required String semester,
    required String day,
    required int periodNumber,
    required String lectureType,
    required String room,
    required String subjectId,
    required String subjectCode,
    required String subjectName,
    required String teacherId,
    required String teacherName,
  }) async {
    final semesterNumber = _parseSemester(semester);
    final classKey = '${branchId}_$semester';
    final timing = _getPeriodTiming(periodNumber);

    final docId =
        'tt_${branchId.toLowerCase()}_${semester}_${day.substring(0, 3).toLowerCase()}_p$periodNumber';

    await _timetableRef.doc(docId).set({
      'branchId': branchId,
      'semester': semesterNumber,
      'classKey': classKey,
      'day': day,
      'periodNumber': periodNumber,
      'startTime': timing['startTime'],
      'endTime': timing['endTime'],
      'subjectId': subjectId,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'lectureType': lectureType,
      'room': room,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateTimetableEntry({
    required String docId,
    required String branchId,
    required String semester,
    required String day,
    required int periodNumber,
    required String lectureType,
    required String room,
    required String subjectId,
    required String subjectCode,
    required String subjectName,
    required String teacherId,
    required String teacherName,
  }) async {
    final semesterNumber = _parseSemester(semester);
    final classKey = '${branchId}_$semester';
    final timing = _getPeriodTiming(periodNumber);

    await _timetableRef.doc(docId).update({
      'branchId': branchId,
      'semester': semesterNumber,
      'classKey': classKey,
      'day': day,
      'periodNumber': periodNumber,
      'startTime': timing['startTime'],
      'endTime': timing['endTime'],
      'subjectId': subjectId,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'lectureType': lectureType,
      'room': room,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTimetableEntry(String docId) async {
    await _timetableRef.doc(docId).delete();
  }

  Map<String, String> _getPeriodTiming(int periodNumber) {
    const periodTimes = {
      1: '09:00 - 10:00',
      2: '10:00 - 11:00',
      3: '11:00 - 12:00',
      4: '12:00 - 01:00',
      5: '02:00 - 03:00',
      6: '03:00 - 04:00',
      7: '04:00 - 05:00',
    };

    final raw = periodTimes[periodNumber];
    if (raw == null) {
      throw SchemaException(
        collection: 'timetable',
        documentId: '<write>',
        field: 'periodNumber',
        message: 'expected a supported timetable period',
      );
    }
    final parts = raw.split(' - ');

    return {
      'startTime': parts.isNotEmpty ? parts.first : '',
      'endTime': parts.length > 1 ? parts.last : '',
    };
  }

  Stream<List<TimetableModel>> getClassTimetable(
    String branchId,
    String semester,
  ) {
    final semesterNumber = _parseSemester(semester);
    return _timetableRef
        .where('branchId', isEqualTo: branchId)
        .where('semester', isEqualTo: semesterNumber)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            return TimetableModel.fromLegacyMap(doc.data(), documentId: doc.id);
          }).toList(),
        );
  }
}

int _parseSemester(String value) {
  final parsed = int.tryParse(value.trim());
  if (parsed == null) {
    throw SchemaException(
      collection: 'timetable',
      documentId: '<query-or-write>',
      field: 'semester',
      message: 'expected a numeric semester',
    );
  }
  return parsed;
}
