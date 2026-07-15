import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/models/attendance_stats_model.dart';

class AttendanceAnalyticsService {
  
  // a) calculateAttendancePercentage
  double calculateAttendancePercentage(List<AttendanceModel> attendanceRecords) {
    if (attendanceRecords.isEmpty) return 0.0;
    
    final attendedCount = attendanceRecords.where((r) => r.isPresent).length;
    return (attendedCount / attendanceRecords.length) * 100;
  }

  // b) getStudentAttendanceStats
  AttendanceStats getStudentAttendanceStats(List<AttendanceModel> attendanceRecords) {
    final total = attendanceRecords.length;
    final attended = attendanceRecords.where((r) => r.isPresent).length;
    final percentage = total == 0 ? 0.0 : (attended / total) * 100;

    return AttendanceStats(
      totalLectures: total,
      attendedLectures: attended,
      percentage: percentage,
    );
  }

  // c) getLowAttendanceStudents (Mock implementation: logic depends on group data)
  // Assumes input is Map<studentId, List<AttendanceModel>>
  List<String> getLowAttendanceStudents(Map<String, List<AttendanceModel>> studentsAttendance, double threshold) {
    return studentsAttendance.entries
        .where((entry) => calculateAttendancePercentage(entry.value) < threshold)
        .map((entry) => entry.key)
        .toList();
  }

  // d) getWeeklyAttendance
  List<ChartData> getWeeklyAttendance(List<AttendanceModel> attendanceRecords) {
    final Map<String, List<AttendanceModel>> grouped = {};
    
    for (var record in attendanceRecords) {
      final weekId = "${record.timestamp.year}-W${_getWeekOfYear(record.timestamp)}";
      grouped.putIfAbsent(weekId, () => []).add(record);
    }

    return grouped.entries.map((entry) {
      final percentage = calculateAttendancePercentage(entry.value);
      return ChartData(label: entry.key, value: percentage);
    }).toList();
  }

  // e) getMonthlyAttendance
  List<ChartData> getMonthlyAttendance(List<AttendanceModel> attendanceRecords) {
    final Map<String, List<AttendanceModel>> grouped = {};
    
    for (var record in attendanceRecords) {
      final monthId = "${record.timestamp.year}-${record.timestamp.month.toString().padLeft(2, '0')}";
      grouped.putIfAbsent(monthId, () => []).add(record);
    }

    return grouped.entries.map((entry) {
      final percentage = calculateAttendancePercentage(entry.value);
      return ChartData(label: entry.key, value: percentage);
    }).toList();
  }

  // Helper
  int _getWeekOfYear(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final int pastDaysOfYear = date.difference(firstDayOfYear).inDays;
    return ((pastDaysOfYear - date.weekday + 10) / 7).floor();
  }
}
