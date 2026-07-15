import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/attendance_model.dart';

class AttendanceFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Helper to build the path to the lecture's attendance subcollection
  CollectionReference<Map<String, dynamic>> _getAttendanceCollection({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
  }) {
    return _firestore
        .collection('branches')
        .doc(branchId)
        .collection('semesters')
        .doc(semesterId)
        .collection('subjects')
        .doc(subjectId)
        .collection('lectures')
        .doc(lectureId)
        .collection('attendance');
  }

  Future<void> markAttendance({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
    required String studentId,
    required bool isPresent,
  }) async {
    final attendanceRef = _getAttendanceCollection(
      branchId: branchId,
      semesterId: semesterId,
      subjectId: subjectId,
      lectureId: lectureId,
    );

    await attendanceRef.doc(studentId).set({
      'isPresent': isPresent,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<List<AttendanceModel>> getAttendanceByLecture({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
  }) async {
    final attendanceRef = _getAttendanceCollection(
      branchId: branchId,
      semesterId: semesterId,
      subjectId: subjectId,
      lectureId: lectureId,
    );

    final snapshot = await attendanceRef.get();
    return snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Example of how to retrieve individual student attendance (if needed)
  Future<AttendanceModel?> getStudentAttendance({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
    required String studentId,
  }) async {
    final doc = await _getAttendanceCollection(
      branchId: branchId,
      semesterId: semesterId,
      subjectId: subjectId,
      lectureId: lectureId,
    )
        .doc(studentId)
        .get();

    if (!doc.exists) return null;
    return AttendanceModel.fromMap(doc.data()!, doc.id);
  }
}
