// Example Usage of AttendanceAnalyticsService
import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/services/attendance_analytics_service.dart';

void exampleAnalyticsUsage() {
  final analyticsService = AttendanceAnalyticsService();

  // Mock Data
  final records = [
    AttendanceModel(studentId: 's1', isPresent: true, timestamp: DateTime(2026, 7, 1), markedBy: 't1'),
    AttendanceModel(studentId: 's1', isPresent: false, timestamp: DateTime(2026, 7, 5), markedBy: 't1'),
    AttendanceModel(studentId: 's1', isPresent: true, timestamp: DateTime(2026, 7, 10), markedBy: 't1'),
  ];

  // 1. Get Stats
  final stats = analyticsService.getStudentAttendanceStats(records);
  print('Attendance Pct: ${stats.percentage}%');

  // 2. Weekly grouping for chart
  final weeklyData = analyticsService.getWeeklyAttendance(records);
  print('Weekly Data: ${weeklyData.map((d) => '${d.label}: ${d.value}%').toList()}');
}
