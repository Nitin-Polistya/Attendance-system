import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/student_model.dart';

class StudentFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _studentsRef =>
      _firestore.collection('students');

  Future<void> addStudent({
    required String studentDocId,
    required String name,
    required String rollNumber,
    required String branchId,
    required int semester,
    required String email,
    required String phone,
    bool isActive = true,
  }) async {
    await _studentsRef.doc(studentDocId).set({
      'name': name.trim(),
      'rollNumber': rollNumber.trim(),
      'branchId': branchId.trim(),
      'semester': semester,
      'email': email.trim(),
      'phone': phone.trim(),
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<StudentModel?> loginStudent(String rollNumber) async {
    final snapshot = await _studentsRef
        .where('rollNumber', isEqualTo: rollNumber)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final data = snapshot.docs.first.data();
    final doc = snapshot.docs.first;

    return StudentModel(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      rollNo: (data['rollNumber'] ?? '').toString(),
      branchId: (data['branchId'] ?? '').toString(),
      semester: (data['semester'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
    );
  }

  Future<StudentModel?> getStudentByRollNumber(String rollNumber) async {
    final snapshot = await _studentsRef
        .where('rollNumber', isEqualTo: rollNumber)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final data = snapshot.docs.first.data();
    final doc = snapshot.docs.first;

    return StudentModel(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      rollNo: (data['rollNumber'] ?? '').toString(),
      branchId: (data['branchId'] ?? '').toString(),
      semester: (data['semester'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStudents(
    String branchId,
    int semester,
  ) {
    return _studentsRef
        .where('branchId', isEqualTo: branchId)
        .where('semester', isEqualTo: semester)
        .where('isActive', isEqualTo: true)
        .snapshots();
  }

  Stream<int> getStudentsCount() {
    return _studentsRef.snapshots().map((snapshot) => snapshot.docs.length);
  }
}
