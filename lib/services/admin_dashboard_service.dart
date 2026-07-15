import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/dashboard_stats_model.dart';

class AdminDashboardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<DashboardStatsModel> fetchDashboardStats() async {
    final results = await Future.wait([
      _firestore
          .collection('teachers')
          .where('isActive', isEqualTo: true)
          .get(),
      _firestore
          .collection('students')
          .where('isActive', isEqualTo: true)
          .get(),
      _firestore
          .collection('subjects')
          .where('isActive', isEqualTo: true)
          .get(),
      _firestore
          .collection('timetable')
          .where('isActive', isEqualTo: true)
          .get(),
      _firestore
          .collection('announcements')
          .where('isActive', isEqualTo: true)
          .get(),
      _firestore
          .collection('branches')
          .where('isActive', isEqualTo: true)
          .get(),
    ]);

    return DashboardStatsModel(
      totalTeachers: results[0].docs.length,
      totalStudents: results[1].docs.length,
      totalSubjects: results[2].docs.length,
      totalTimetableEntries: results[3].docs.length,
      totalAnnouncements: results[4].docs.length,
      totalBranches: results[5].docs.length,
    );
  }

  Future<List<Map<String, dynamic>>> fetchRecentActivity() async {
    final announcementSnap = await _firestore
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .limit(3)
        .get();

    final teacherSnap = await _firestore
        .collection('teachers')
        .orderBy('createdAt', descending: true)
        .limit(2)
        .get();

    final recentAnnouncements = announcementSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': 'announcement',
        'title': (data['title'] ?? 'Untitled').toString(),
        'subtitle': 'By ${(data['senderName'] ?? 'Unknown').toString()}',
      };
    }).toList();

    final recentTeachers = teacherSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': 'teacher',
        'title': (data['name'] ?? 'Unnamed teacher').toString(),
        'subtitle': 'Teacher ID: ${(data['teacherId'] ?? '-').toString()}',
      };
    }).toList();

    return [
      ...recentAnnouncements,
      ...recentTeachers,
    ];
  }
}