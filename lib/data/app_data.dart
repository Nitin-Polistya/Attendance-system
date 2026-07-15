import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/announcement_model.dart';
import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/models/subject_model.dart';
import 'package:demo_app/models/teacher_model.dart';
import 'package:demo_app/models/timetable_model.dart';

class AppData {
  static List<TeacherModel> teachers = [
    TeacherModel(
      id: 'T001',
      name: 'Dr. Rajesh Kumar',
      email: 'rajesh@siet.edu',
      branchIds: const ['CS_CYBER'],
      phone: '9876543210',
      subjects: const [],
      isActive: true,
      createdAt: null,
      updatedAt: null,
    ),
    TeacherModel(
      id: 'T002',
      name: 'Prof. Anjali Sharma',
      email: 'anjali@siet.edu',
      branchIds: const ['CS_AI'],
      phone: '9876543211',
      subjects: const [],
      isActive: true,
      createdAt: null,
      updatedAt: null,
    ),
  ];

  static List<StudentModel> students = [
    StudentModel(
      id: 'S001',
      name: 'Nitin',
      rollNo: '23CS001',
      branchId: 'CSE',
      semester: '6',
      email: 'nitin@siet.edu',
      phone: '9999999991',
    ),
    StudentModel(
      id: 'S002',
      name: 'Rahul',
      rollNo: '23CS002',
      branchId: 'CSE',
      semester: '6',
      email: 'rahul@siet.edu',
      phone: '9999999992',
    ),
  ];

  static List<SubjectModel> subjects = [
    SubjectModel(
      id: 'SUB001',
      subjectCode: 'CS601',
      subjectName: 'Cyber Security',
      branchId: 'CSE',
      semester: '6',
      teacherId: 'T001',
      teacherName: 'Dr. Rajesh Kumar',
    ),
    SubjectModel(
      id: 'SUB002',
      subjectCode: 'CS602',
      subjectName: 'Cloud Computing',
      branchId: 'CSE',
      semester: '6',
      teacherId: 'T002',
      teacherName: 'Prof. Anjali Sharma',
    ),
  ];

  static List<TimetableModel> timetable = [
    TimetableModel(
      id: 'TT001',
      branchId: 'CSE',
      semester: '6',
      day: 'Monday',
      period: 1,
      subjectId: 'SUB001',
      subjectCode: 'CS601',
      subjectName: 'Cyber Security',
      teacherId: 'T001',
      teacherName: 'Dr. Rajesh Kumar',
      lectureType: 'Theory',
      room: 'A-201',
    ),
    TimetableModel(
      id: 'TT002',
      branchId: 'CSE',
      semester: '6',
      day: 'Monday',
      period: 2,
      subjectId: 'SUB002',
      subjectCode: 'CS602',
      subjectName: 'Cloud Computing',
      teacherId: 'T002',
      teacherName: 'Prof. Anjali Sharma',
      lectureType: 'Theory',
      room: 'A-202',
    ),
  ];

  static List<AttendanceModel> attendanceRecords = [];

  static List<AnnouncementModel> announcements = [
    AnnouncementModel(
      id: 'ANN001',
      title: 'Welcome',
      message: 'Classes will start from Monday.',
      senderId: 'ADMIN',
      senderName: 'Admin',
      senderRole: 'Admin',
      createdAt: DateTime.now(),
    ),
  ];

  static TeacherModel? getTeacherById(String teacherId) {
    try {
      return teachers.firstWhere((teacher) => teacher.id == teacherId);
    } catch (e) {
      return null;
    }
  }

  static StudentModel? getStudentByRollNo(String rollNo) {
    try {
      return students.firstWhere((student) => student.rollNo == rollNo);
    } catch (e) {
      return null;
    }
  }

  static SubjectModel? getSubjectById(String subjectId) {
    try {
      return subjects.firstWhere((subject) => subject.id == subjectId);
    } catch (e) {
      return null;
    }
  }

  static List<SubjectModel> getSubjectsByClass(String branchId, String semester) {
    return subjects
        .where(
          (subject) =>
              subject.branchId == branchId && subject.semester == semester,
        )
        .toList();
  }

  static List<StudentModel> getStudentsByClass(String branchId, String semester) {
    return students
        .where(
          (student) =>
              student.branchId == branchId && student.semester == semester,
        )
        .toList();
  }

  static List<TimetableModel> getTeacherTimetable(String teacherId) {
    return timetable.where((entry) => entry.teacherId == teacherId).toList();
  }

  static List<TimetableModel> getClassTimetable(String branchId, String semester) {
    return timetable
        .where((entry) => entry.branchId == branchId && entry.semester == semester)
        .toList();
  }

  static void addTeacher(TeacherModel teacher) {
    teachers.add(teacher);
  }

  static void updateTeacher(String teacherId, TeacherModel updatedTeacher) {
    final index = teachers.indexWhere(
      (teacher) => teacher.id == teacherId,
    );

    if (index != -1) {
      teachers[index] = updatedTeacher;

      for (int i = 0; i < subjects.length; i++) {
        if (subjects[i].teacherId == teacherId) {
          subjects[i] = subjects[i].copyWith(
            teacherName: updatedTeacher.name,
            teacherId: updatedTeacher.id,
          );
        }
      }

      for (int i = 0; i < timetable.length; i++) {
        if (timetable[i].teacherId == teacherId) {
          timetable[i] = timetable[i].copyWith(
            teacherName: updatedTeacher.name,
            teacherId: updatedTeacher.id,
          );
        }
      }
    }
  }

  static void deleteTeacher(String teacherId) {
    teachers.removeWhere((teacher) => teacher.id == teacherId);
  }

  static void addSubject(SubjectModel subject) {
    subjects.add(subject);
  }

  static void updateSubject(String id, SubjectModel updatedSubject) {
    final index = subjects.indexWhere((subject) => subject.id == id);
    if (index != -1) {
      subjects[index] = updatedSubject;
    }
  }

  static void deleteSubject(String id) {
    subjects.removeWhere((subject) => subject.id == id);
  }

  static void addAnnouncement(AnnouncementModel announcement) {
    announcements.insert(0, announcement);
  }

  static void deleteAnnouncement(String id) {
    announcements.removeWhere((announcement) => announcement.id == id);
  }

  static bool hasTeacherTimetableConflict({
    required String teacherId,
    required String day,
    required int period,
    String? excludeId,
  }) {
    return timetable.any(
      (entry) =>
          entry.teacherId == teacherId &&
          entry.day == day &&
          entry.period == period &&
          entry.id != excludeId,
    );
  }

  static bool hasClassTimetableConflict({
    required String branchId,
    required String semester,
    required String day,
    required int period,
    String? excludeId,
  }) {
    return timetable.any(
      (entry) =>
          entry.branchId == branchId &&
          entry.semester == semester &&
          entry.day == day &&
          entry.period == period &&
          entry.id != excludeId,
    );
  }

  static void addTimetableEntry(TimetableModel entry) {
    timetable.add(entry);
  }

  static void updateTimetableEntry(String id, TimetableModel updatedEntry) {
    final index = timetable.indexWhere((entry) => entry.id == id);
    if (index != -1) {
      timetable[index] = updatedEntry;
    }
  }

  static void deleteTimetableEntry(String id) {
    timetable.removeWhere((entry) => entry.id == id);
  }

  static void saveAttendance(AttendanceModel newRecord) {
    final index = attendanceRecords.indexWhere(
      (record) =>
          record.teacherId == newRecord.teacherId &&
          record.branchId == newRecord.branchId &&
          record.semester == newRecord.semester &&
          record.date == newRecord.date &&
          record.period == newRecord.period &&
          record.subjectCode == newRecord.subjectCode,
    );

    if (index != -1) {
      attendanceRecords[index] = newRecord;
    } else {
      attendanceRecords.add(newRecord);
    }
  }

  static List<AttendanceModel> getAttendanceHistoryForTeacher(String teacherId) {
    return attendanceRecords
        .where((record) => record.teacherId == teacherId)
        .toList();
  }

  static List<AttendanceModel> getAttendanceHistoryForStudent(String rollNo) {
    return attendanceRecords
        .where((record) => record.studentAttendance.any((e) => e.studentId == rollNo))
        .toList();
  }
}
