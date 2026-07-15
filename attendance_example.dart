// Example Usage of the refined hierarchical AttendanceService
import 'package:demo_app/services/attendance_service.dart';

void exampleUsage() async {
  final attendanceService = AttendanceService();

  const branchId = 'cs_department';
  const semesterId = 'sem_2026_fall';
  const subjectId = 'math101';
  const lectureId = 'lecture_2026_07_08_p1';
  const teacherId = 'teacher_abc';

  // 1. Marking attendance for multiple students using batch write
  final Map<String, bool> attendanceMap = {
    'student_123': true,
    'student_456': false,
    'student_789': true,
  };

  await attendanceService.markAttendanceForLecture(
    branchId: branchId,
    semesterId: semesterId,
    subjectId: subjectId,
    lectureId: lectureId,
    teacherId: teacherId,
    attendanceMap: attendanceMap,
  );
  print('Attendance marked successfully.');

  // 2. Fetching lecture attendance
  final lectureAttendance = await attendanceService.getLectureAttendance(
    branchId: branchId,
    semesterId: semesterId,
    subjectId: subjectId,
    lectureId: lectureId,
  );
  
  for (var entry in lectureAttendance) {
    print('Student: ${entry.studentId}, Present: ${entry.isPresent}, MarkedBy: ${entry.markedBy}');
  }

  // 3. Updating individual student attendance
  await attendanceService.updateAttendance(
    branchId: branchId,
    semesterId: semesterId,
    subjectId: subjectId,
    lectureId: lectureId,
    studentId: 'student_456',
    isPresent: true,
    teacherId: teacherId,
  );
  print('Student 456 attendance updated.');
}
