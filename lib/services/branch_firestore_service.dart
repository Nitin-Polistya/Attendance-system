import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/branch_model.dart';

class BranchFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _branchesRef =>
      _firestore.collection('branches');

  Stream<List<BranchModel>> getBranchesStream() {
    return _branchesRef.orderBy('displayOrder').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => BranchModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Stream<List<BranchModel>> getActiveBranchesStream() {
    return _branchesRef
        .where('isActive', isEqualTo: true)
        .orderBy('displayOrder')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BranchModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<bool> _isBranchCodeTaken(String branchCode, {String? excludeId}) async {
    final query = await _branchesRef
        .where('branchCode', isEqualTo: branchCode.trim().toUpperCase())
        .get();

    for (final doc in query.docs) {
      if (doc.id != excludeId) return true;
    }
    return false;
  }

  Future<bool> _isBranchNameTaken(String branchName, {String? excludeId}) async {
    final query = await _branchesRef
        .where('branchName', isEqualTo: branchName.trim())
        .get();

    for (final doc in query.docs) {
      if (doc.id != excludeId) return true;
    }
    return false;
  }

  Future<void> addBranch({
    required String branchName,
    required String branchCode,
    required int displayOrder,
    bool isActive = true,
  }) async {
    final cleanedName = branchName.trim();
    final cleanedCode = branchCode.trim().toUpperCase();

    if (cleanedName.isEmpty || cleanedCode.isEmpty) {
      throw Exception('Branch name and code are required.');
    }

    final codeTaken = await _isBranchCodeTaken(cleanedCode);
    if (codeTaken) {
      throw Exception('Branch code already exists.');
    }

    final nameTaken = await _isBranchNameTaken(cleanedName);
    if (nameTaken) {
      throw Exception('Branch name already exists.');
    }

    await _branchesRef.add({
      'branchName': cleanedName,
      'branchCode': cleanedCode,
      'isActive': isActive,
      'displayOrder': displayOrder,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateBranch({
    required String docId,
    required String branchName,
    required String branchCode,
    required int displayOrder,
    required bool isActive,
  }) async {
    final cleanedName = branchName.trim();
    final cleanedCode = branchCode.trim().toUpperCase();

    if (cleanedName.isEmpty || cleanedCode.isEmpty) {
      throw Exception('Branch name and code are required.');
    }

    final codeTaken = await _isBranchCodeTaken(cleanedCode, excludeId: docId);
    if (codeTaken) {
      throw Exception('Branch code already exists.');
    }

    final nameTaken = await _isBranchNameTaken(cleanedName, excludeId: docId);
    if (nameTaken) {
      throw Exception('Branch name already exists.');
    }

    await _branchesRef.doc(docId).update({
      'branchName': cleanedName,
      'branchCode': cleanedCode,
      'displayOrder': displayOrder,
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> toggleBranchStatus({
    required String docId,
    required bool currentStatus,
  }) async {
    await _branchesRef.doc(docId).update({
      'isActive': !currentStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteBranch(String docId) async {
    final students = await _firestore
        .collection('students')
        .where('branch', isEqualTo: docId)
        .limit(1)
        .get();

    final subjects = await _firestore
        .collection('subjects')
        .where('branch', isEqualTo: docId)
        .limit(1)
        .get();

    final timetable = await _firestore
        .collection('timetable')
        .where('branch', isEqualTo: docId)
        .limit(1)
        .get();

    if (students.docs.isNotEmpty ||
        subjects.docs.isNotEmpty ||
        timetable.docs.isNotEmpty) {
      throw Exception(
        'This branch is already used in students, subjects, or timetable. Deactivate it instead of deleting.',
      );
    }

    await _branchesRef.doc(docId).delete();
  }

  Future<int> getActiveBranchesCount() async {
    final snapshot = await _branchesRef
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs.length;
  }
}