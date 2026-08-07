import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';
import 'package:demo_app/models/announcement_model.dart';
import 'package:demo_app/models/attendance_entry_model.dart';
import 'package:demo_app/models/attendance_session_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/models/subject_model.dart';
import 'package:demo_app/models/teacher_model.dart';
import 'package:demo_app/models/timetable_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final timestamp = Timestamp.fromDate(DateTime.utc(2026, 1, 2, 3, 4, 5));

  group('canonical profile and reference models', () {
    test('student round-trips canonical fields and rejects legacy writes', () {
      final model = StudentModel.fromFirestore(
        documentId: 'student-1',
        data: {
          'uid': 'uid-1',
          'name': 'Ada Student',
          'rollNumber': ' S-01 ',
          'rollNumberNormalized': 'S-01',
          'branchId': 'branch-1',
          'semester': 6,
          'isActive': true,
          'createdAt': timestamp,
          'updatedAt': timestamp,
        },
      );

      final serialized = model.toFirestore();
      expect(serialized['semester'], 6);
      expect(serialized['rollNumberNormalized'], 'S-01');
      expect(serialized.containsKey('rollNo'), isFalse);
      expect(serialized.containsKey('branch'), isFalse);
      expect(
        StudentModel.fromFirestore(
          documentId: 'student-1',
          data: serialized.cast<String, Object?>(),
        ).uid,
        'uid-1',
      );
    });

    test(
      'student legacy aliases are explicit and numeric strings are coerced',
      () {
        final model = StudentModel.fromLegacyMap({
          'name': 'Legacy Student',
          'rollNo': 'S-02',
          'branch': 'branch-2',
          'semester': '5',
          'isActive': true,
        }, documentId: 'student-2');

        expect(model.rollNumber, 'S-02');
        expect(model.branchId, 'branch-2');
        expect(model.semester, 5);
        expect(model.uid, isNull);
      },
    );

    test('student parser rejects missing timestamps and invalid integers', () {
      final data = _studentData()..remove('createdAt');
      expect(
        () => StudentModel.fromFirestore(documentId: 'student-1', data: data),
        throwsA(isA<SchemaException>()),
      );

      expect(
        () => StudentModel.fromLegacyMap({
          ..._legacyStudentData(),
          'semester': 'six',
        }, documentId: 'student-1'),
        throwsA(isA<SchemaException>()),
      );
    });

    test('teacher canonical model preserves assignment IDs', () {
      final model = TeacherModel.fromCanonicalMap({
        'uid': 'uid-teacher',
        'teacherCode': 'T-01',
        'name': 'Teacher One',
        'branchIds': ['branch-1'],
        'subjectIds': ['subject-1'],
        'isActive': true,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      }, documentId: 'teacher-1');

      final serialized = model.toFirestore();
      expect(serialized['uid'], 'uid-teacher');
      expect(serialized['subjectIds'], ['subject-1']);
      expect(serialized.containsKey('subjects'), isFalse);
      expect(serialized.containsKey('id'), isFalse);
    });

    test('teacher legacy subject alias is read without being written', () {
      final model = TeacherModel.fromLegacyMap({
        'id': 'T-02',
        'name': 'Legacy Teacher',
        'branchIds': ['branch-1'],
        'subjects': ['subject-2'],
        'isActive': true,
      }, documentId: 'teacher-2');

      expect(model.teacherCode, 'T-02');
      expect(model.subjectIds, ['subject-2']);
      expect(model.uid, isNull);
    });

    test('branch canonical parser requires display order and timestamps', () {
      final model = BranchModel.fromCanonicalMap({
        'code': 'CSE',
        'codeNormalized': 'CSE',
        'name': 'Computer Science',
        'isActive': true,
        'displayOrder': 1,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      }, documentId: 'branch-1');

      expect(model.codeNormalized, 'CSE');
      expect(model.toFirestore()['codeNormalized'], 'CSE');

      final missingOrder = _branchData()..remove('displayOrder');
      expect(
        () =>
            BranchModel.fromCanonicalMap(missingOrder, documentId: 'branch-1'),
        throwsA(isA<SchemaException>()),
      );
    });

    test('subject and timetable use integer semester and canonical names', () {
      final subject = SubjectModel.fromLegacyMap({
        'subjectCode': 'CS-1',
        'subjectName': 'Security',
        'branchId': 'branch-1',
        'semester': '6',
        'teacherId': 'teacher-1',
        'teacherName': 'Teacher One',
        'isActive': true,
      }, documentId: 'subject-1');
      expect(subject.semester, 6);
      expect(subject.uniquenessKey, 'branch-1|6|CS-1');

      final timetable = TimetableModel.fromLegacyMap({
        'branchId': 'branch-1',
        'semester': '6',
        'day': 'Monday',
        'period': '2',
        'subjectId': 'subject-1',
        'subjectCode': 'CS-1',
        'subjectName': 'Security',
        'teacherId': 'teacher-1',
        'teacherName': 'Teacher One',
        'isActive': true,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      }, documentId: 'slot-1');
      expect(timetable.periodNumber, 2);
      expect(timetable.toFirestore()['periodNumber'], 2);
      expect(timetable.toFirestore().containsKey('day'), isFalse);
    });
  });

  group('announcements and attendance models', () {
    test('announcement canonical serializer uses Timestamp values', () {
      final model = AnnouncementModel.fromCanonicalMap({
        'senderUid': 'uid-admin',
        'senderName': 'Administrator',
        'senderRole': 'admin',
        'title': 'Notice',
        'body': 'Canonical body',
        'audience': 'students',
        'branchIds': ['branch-1'],
        'semesters': [6],
        'isActive': true,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      }, documentId: 'announcement-1');

      final serialized = model.toFirestore();
      expect(serialized['createdAt'], timestamp);
      expect(serialized['updatedAt'], timestamp);
      expect(serialized['body'], 'Canonical body');
      expect(serialized.containsKey('message'), isFalse);
    });

    test('announcement legacy aliases include audienceType and ISO dates', () {
      final model = AnnouncementModel.fromLegacyMap({
        'senderId': 'uid-teacher',
        'senderRole': 'teacher',
        'title': 'Legacy notice',
        'message': 'Legacy body',
        'audienceType': 'teachers',
        'targetBranches': ['branch-1'],
        'targetSemesters': ['6'],
        'isActive': true,
        'createdAt': '2026-01-02T03:04:05Z',
      }, documentId: 'announcement-2');

      expect(model.senderUid, 'uid-teacher');
      expect(model.audience, AnnouncementAudience.teachers);
      expect(model.semesters, [6]);
      expect(model.createdAt.toUtc(), timestamp.toDate().toUtc());
    });

    test(
      'attendance session rejects missing identity and round-trips status',
      () {
        final session = AttendanceSessionModel.fromFirestore(
          documentId: 'session-1',
          data: {
            'branchId': 'branch-1',
            'semester': 6,
            'subjectId': 'subject-1',
            'teacherId': 'teacher-1',
            'timetableSlotId': 'slot-1',
            'attendanceDate': timestamp,
            'periodNumber': 2,
            'status': 'submitted',
            'createdAt': timestamp,
            'updatedAt': timestamp,
          },
        );

        expect(session.status, AttendanceSessionStatus.submitted);
        expect(session.toFirestore()['attendanceDate'], timestamp);

        final missingTeacher = <String, Object?>{
          'branchId': 'branch-1',
          'semester': 6,
          'subjectId': 'subject-1',
          'timetableSlotId': 'slot-1',
          'attendanceDate': timestamp,
          'periodNumber': 2,
          'status': 'draft',
          'createdAt': timestamp,
          'updatedAt': timestamp,
        };
        expect(
          () => AttendanceSessionModel.fromFirestore(
            documentId: 'session-1',
            data: missingTeacher,
          ),
          throwsA(isA<SchemaException>()),
        );
      },
    );

    test('attendance entries support every typed status and enforce IDs', () {
      for (final status in AttendanceStatus.values) {
        final entry = AttendanceEntryModel.fromFirestore(
          documentId: 'student-1',
          data: {
            'studentId': 'student-1',
            'status': status.value,
            'markedAt': timestamp,
            'markedByUid': 'uid-teacher',
          },
        );
        expect(entry.status, status);
        expect(entry.toFirestore()['status'], status.value);
      }

      expect(
        () => AttendanceEntryModel.fromFirestore(
          documentId: 'student-1',
          data: {
            'studentId': 'student-2',
            'status': 'present',
            'markedAt': timestamp,
            'markedByUid': 'uid-teacher',
          },
        ),
        throwsA(isA<SchemaException>()),
      );
    });

    test('legacy attendance without an audit marker is rejected', () {
      expect(
        () => AttendanceEntryModel.fromLegacyMap({
          'isPresent': true,
          'timestamp': timestamp,
        }, documentId: 'student-1'),
        throwsA(isA<SchemaException>()),
      );
    });
  });
}

Map<String, Object?> _studentData() => {
  'uid': 'uid-1',
  'name': 'Ada Student',
  'rollNumber': 'S-01',
  'rollNumberNormalized': 'S-01',
  'branchId': 'branch-1',
  'semester': 6,
  'isActive': true,
  'createdAt': Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
};

Map<String, Object?> _legacyStudentData() => {
  'name': 'Legacy Student',
  'rollNo': 'S-01',
  'branch': 'branch-1',
  'semester': '6',
  'isActive': true,
};

Map<String, Object?> _branchData() => {
  'code': 'CSE',
  'codeNormalized': 'CSE',
  'name': 'Computer Science',
  'isActive': true,
  'displayOrder': 1,
  'createdAt': Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
};
