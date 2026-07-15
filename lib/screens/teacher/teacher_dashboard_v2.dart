import 'package:flutter/material.dart';
import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/services/attendance_service.dart';
import 'package:demo_app/services/attendance_analytics_service.dart';
import 'package:demo_app/widgets/attendance_widgets.dart';

class TeacherDashboard extends StatelessWidget {
  final String branchId;
  final String semesterId;
  final String subjectId;
  final String lectureId;
  final AttendanceService _service = AttendanceService();
  final AttendanceAnalyticsService _analytics = AttendanceAnalyticsService();

  TeacherDashboard({
    super.key,
    required this.branchId,
    required this.semesterId,
    required this.subjectId,
    required this.lectureId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class Attendance Overview')),
      body: FutureBuilder<List<AttendanceModel>>(
        future: _service.getLectureAttendance(
          branchId: branchId,
          semesterId: semesterId,
          subjectId: subjectId,
          lectureId: lectureId,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No attendance data for this lecture.'));
          }

          final records = snapshot.data!;
          final stats = _analytics.getStudentAttendanceStats(records);

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                AttendanceCard(
                  title: 'Average Attendance', 
                  percentage: stats.percentage, 
                  color: stats.percentage < 75 ? Colors.red : Colors.green
                ),
                const SizedBox(height: 20),
                const Text('Students Below 75%', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                // This would be replaced with actual filtering logic in a real app
                ...records
                    .where((r) => !r.isPresent)
                    .map((r) => ListTile(title: Text('Student ID: ${r.studentId}'))),
              ],
            ),
          );
        },
      ),
    );
  }
}
