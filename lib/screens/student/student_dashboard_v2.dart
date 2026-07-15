import 'package:flutter/material.dart';
import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/services/attendance_service.dart';
import 'package:demo_app/services/attendance_analytics_service.dart';
import 'package:demo_app/widgets/attendance_widgets.dart';

class StudentDashboard extends StatelessWidget {
  final String studentId;
  final AttendanceService _service = AttendanceService();
  final AttendanceAnalyticsService _analytics = AttendanceAnalyticsService();

  StudentDashboard({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Dashboard')),
      body: FutureBuilder<List<AttendanceModel>>(
        future: _service.getStudentAttendance(studentId: studentId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No attendance records found.'));
          }

          final records = snapshot.data!;
          final stats = _analytics.getStudentAttendanceStats(records);
          final weeklyData = _analytics.getWeeklyAttendance(records);

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                if (stats.percentage < 75.0)
                  const WarningBanner(message: 'Attendance below 75%!'),
                const SizedBox(height: 16),
                AttendanceCard(title: 'Overall Attendance', percentage: stats.percentage, color: stats.percentage < 75 ? Colors.red : Colors.green),
                const SizedBox(height: 20),
                const Text('Weekly Trends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                LineChartWidget(data: weeklyData),
              ],
            ),
          );
        },
      ),
    );
  }
}
