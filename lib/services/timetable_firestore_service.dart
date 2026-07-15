import 'package:cloud_firestore/cloud_firestore.dart';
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
        final data = doc.data();

        return TimetableModel(
          id: doc.id,
          branchId: (data['branchId'] ?? '').toString(),
          semester: (data['semester'] ?? '').toString(),
          day: (data['day'] ?? '').toString(),
          period: ((data['periodNumber'] ?? data['period'] ?? 0) as num).toInt(),
          subjectId: (data['subjectId'] ?? '').toString(),
          subjectCode: (data['subjectCode'] ?? '').toString(),
          subjectName: (data['subjectName'] ?? '').toString(),
          teacherId: (data['teacherId'] ?? '').toString(),
          teacherName: (data['teacherName'] ?? '').toString(),
          lectureType: (data['lectureType'] ?? '').toString(),
          room: (data['room'] ?? '').toString(),
        );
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
    final snapshot = await _timetableRef
        .where('branchId', isEqualTo: branchId)
        .where('semester', isEqualTo: int.tryParse(semester) ?? 0)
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
    final classKey = '${branchId}_$semester';
    final timing = _getPeriodTiming(periodNumber);

    final docId =
        'tt_${branchId.toLowerCase()}_${semester}_${day.substring(0, 3).toLowerCase()}_p$periodNumber';

    await _timetableRef.doc(docId).set({
      'branchId': branchId,
      'semester': int.tryParse(semester) ?? 0,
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
    final classKey = '${branchId}_$semester';
    final timing = _getPeriodTiming(periodNumber);

    await _timetableRef.doc(docId).update({
      'branchId': branchId,
      'semester': int.tryParse(semester) ?? 0,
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

    final raw = periodTimes[periodNumber] ?? '';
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
    return _timetableRef
        .where('branchId', isEqualTo: branchId)
        .where('semester', isEqualTo: int.tryParse(semester) ?? 0)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();

            return TimetableModel(
              id: doc.id,
              branchId: (data['branchId'] ?? '').toString(),
              semester: (data['semester'] ?? '').toString(),
              day: (data['day'] ?? '').toString(),
              period: ((data['periodNumber'] ?? data['period'] ?? 0) as num)
                  .toInt(),
              subjectId: (data['subjectId'] ?? '').toString(),
              subjectCode: (data['subjectCode'] ?? '').toString(),
              subjectName: (data['subjectName'] ?? '').toString(),
              teacherId: (data['teacherId'] ?? '').toString(),
              teacherName: (data['teacherName'] ?? '').toString(),
              lectureType: (data['lectureType'] ?? '').toString(),
              room: (data['room'] ?? '').toString(),
            );
          }).toList(),
        );
  }
}
