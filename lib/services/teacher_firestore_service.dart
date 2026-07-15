import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/teacher_model.dart';

class TeacherFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _teacherRef =>
      _firestore.collection('teachers');

  Stream<List<TeacherModel>> getTeachers() {
    return _teacherRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => TeacherModel.fromFirestore(doc))
              .toList(),
        );
  }

  Future<TeacherModel?> loginTeacher(String teacherId) async {
    final snapshot = await _teacherRef
        .where('id', isEqualTo: teacherId)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    return TeacherModel.fromFirestore(snapshot.docs.first);
  }

  Future<void> addTeacher(TeacherModel teacher) async {
    final docId = teacher.id;
    await _teacherRef.doc(docId).set({
      ...teacher.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateTeacher(TeacherModel teacher) async {
    await _teacherRef.doc(teacher.id).update({
      'name': teacher.name,
      'email': teacher.email,
      'phone': teacher.phone,
      'branchIds': teacher.branchIds,
      'subjects': teacher.subjects,
      'isActive': teacher.isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTeacher(String docId) async {
    await _teacherRef.doc(docId).delete();
  }
}
