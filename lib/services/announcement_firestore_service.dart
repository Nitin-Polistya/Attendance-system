import 'package:cloud_firestore/cloud_firestore.dart';

class AnnouncementFirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ref =>
      _firestore.collection('announcements');

  Stream<QuerySnapshot<Map<String, dynamic>>> getAnnouncements() {
    return _ref.orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> addAnnouncement({
    required String senderId,
    required String senderName,
    required String senderRole,
    required String title,
    required String message,
    required String audienceType,
    required bool allBranches,
    required bool allSemesters,
    required List<String> targetBranches,
    required List<int> targetSemesters,
    required List<String> targetClassKeys,
    required bool isActive,
  }) async {
    final now = DateTime.now();
    final docId =
        'announcement_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';

    await _ref.doc(docId).set({
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'title': title,
      'message': message,
      'audienceType': audienceType,
      'allBranches': allBranches,
      'allSemesters': allSemesters,
      'targetBranches': targetBranches,
      'targetSemesters': targetSemesters,
      'targetClassKeys': targetClassKeys,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteAnnouncement(String docId) async {
    await _ref.doc(docId).delete();
  }

  // -------------------------------
  // Teacher-side wrapper methods
  // These do NOT affect admin side.
  // -------------------------------

  Future<void> addTeacherAnnouncement({
    required String message,
    required String teacherId,
    required String teacherName,
    required List<String> targetRoles,
    required List<String> targetBranches,
    required List<String> targetSemesters,
  }) async {
    final bool allBranches = targetBranches.isEmpty;
    final bool allSemesters = targetSemesters.isEmpty;

    final List<int> semesterInts = targetSemesters
        .map((e) => int.tryParse(e))
        .where((e) => e != null)
        .cast<int>()
        .toList();

    final List<String> classKeys = [];

    if (!allBranches && !allSemesters) {
      for (final branch in targetBranches) {
        for (final semester in semesterInts) {
          classKeys.add('${branch}_$semester');
        }
      }
    }

    String audienceType;
    if (targetRoles.isEmpty) {
      audienceType = 'students';
    } else if (targetRoles.length == 1) {
      final role = targetRoles.first.toLowerCase();
      if (role == 'teacher') {
        audienceType = 'teachers';
      } else if (role == 'student') {
        audienceType = 'students';
      } else {
        audienceType = 'custom';
      }
    } else {
      audienceType = 'both';
    }

    await addAnnouncement(
      senderId: teacherId,
      senderName: teacherName,
      senderRole: 'teacher',
      title: 'Announcement',
      message: message,
      audienceType: audienceType,
      allBranches: allBranches,
      allSemesters: allSemesters,
      targetBranches: targetBranches,
      targetSemesters: semesterInts,
      targetClassKeys: classKeys,
      isActive: true,
    );
  }

  Future<void> deleteAnnouncementById(String docId) async {
    await deleteAnnouncement(docId);
  }
}