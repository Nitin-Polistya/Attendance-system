import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/attendance_model.dart';

class AttendanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

  // A) markAttendanceForLecture: Use batch write for performance
  Future<void> markAttendanceForLecture({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
    required String teacherId,
    required Map<String, bool> attendanceMap, // Map<studentId, isPresent>
  }) async {
    final batch = _firestore.batch();
    final collection = _getAttendanceCollection(
      branchId: branchId,
      semesterId: semesterId,
      subjectId: subjectId,
      lectureId: lectureId,
    );

    for (var entry in attendanceMap.entries) {
      final docRef = collection.doc(entry.key);
      batch.set(docRef, {
        'isPresent': entry.value,
        'timestamp': FieldValue.serverTimestamp(),
        'markedBy': teacherId,
      });
    }

    await batch.commit();
  }

  // B) updateAttendance: Allow teacher to edit attendance for a specific student
  Future<void> updateAttendance({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
    required String studentId,
    required bool isPresent,
    required String teacherId,
  }) async {
    final docRef = _getAttendanceCollection(
      branchId: branchId,
      semesterId: semesterId,
      subjectId: subjectId,
      lectureId: lectureId,
    ).doc(studentId);

    await docRef.update({
      'isPresent': isPresent,
      'timestamp': FieldValue.serverTimestamp(),
      'markedBy': teacherId,
    });
  }

  // C) getLectureAttendance: Fetch all students' attendance for a lecture
  Future<List<AttendanceModel>> getLectureAttendance({
    required String branchId,
    required String semesterId,
    required String subjectId,
    required String lectureId,
  }) async {
    final snapshot = await _getAttendanceCollection(
      branchId: branchId,
      semesterId: semesterId,
      subjectId: subjectId,
      lectureId: lectureId,
    ).get();

    return snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // D) getStudentAttendance: Fetch attendance across multiple lectures for a student
  // NOTE: This usually requires a collectionGroup query in Firestore.
  // We assume here that 'attendance' is indexed globally as a collection group.
  Future<List<AttendanceModel>> getStudentAttendance({
    required String studentId,
  }) async {
    final snapshot = await _firestore
        .collectionGroup('attendance')
        .where(FieldPath.documentId, isEqualTo: studentId)
        .get();

    return snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<List<AttendanceModel>> getAttendanceByTeacher({
    required String teacherId,
  }) async {
    final snapshot = await _firestore
        .collectionGroup('attendance')
        .where('markedBy', isEqualTo: teacherId)
        .get();

    return snapshot.docs
        .map((doc) => AttendanceModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Helper: Check if attendance already exists for a student
  Future<bool> studentAttendanceExists({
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
    ).doc(studentId).get();

    return doc.exists;
  }
}
