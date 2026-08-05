import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';
import 'package:demo_app/models/subject_model.dart';

class SubjectFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _subjectsRef =>
      _firestore.collection('subjects');

  Stream<List<SubjectModel>> getSubjectsByTeacher([String? teacherId]) {
    Query<Map<String, dynamic>> query = _subjectsRef;

    if (teacherId != null && teacherId.isNotEmpty) {
      query = query.where('teacherId', isEqualTo: teacherId);
    }

    query = query.where('isActive', isEqualTo: true);

    return query.snapshots().map(
      (snapshot) => snapshot.docs.map((doc) {
        return SubjectModel.fromLegacyMap(doc.data(), documentId: doc.id);
      }).toList(),
    );
  }

  Future<void> addSubject({
    required String subjectCode,
    required String subjectName,
    required String branchId,
    required String semester,
    required String teacherId,
    required String teacherName,
  }) async {
    final semesterNumber = _parseSemester(semester);
    final classKey = '${branchId}_$semester';
    final docId = 'subject_$subjectCode';

    await _subjectsRef.doc(docId).set({
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'branchId': branchId,
      'semester': semesterNumber,
      'classKey': classKey,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateSubject({
    required String docId,
    required String subjectCode,
    required String subjectName,
    required String branchId,
    required String semester,
    required String teacherId,
    required String teacherName,
  }) async {
    final semesterNumber = _parseSemester(semester);
    final classKey = '${branchId}_$semester';

    await _subjectsRef.doc(docId).update({
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'branchId': branchId,
      'semester': semesterNumber,
      'classKey': classKey,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteSubject(String docId) async {
    await _subjectsRef.doc(docId).delete();
  }
}

int _parseSemester(String value) {
  final parsed = int.tryParse(value.trim());
  if (parsed == null) {
    throw SchemaException(
      collection: 'subjects',
      documentId: '<write>',
      field: 'semester',
      message: 'expected a numeric semester',
    );
  }
  return parsed;
}
