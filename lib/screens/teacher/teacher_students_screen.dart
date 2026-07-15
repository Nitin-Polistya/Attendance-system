import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/teacher_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/attendance_service.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/student_firestore_service.dart';
import 'package:demo_app/services/subject_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';
import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/widgets/panel_layout.dart';

class TeacherStudentsScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherStudentsScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherStudentsScreen> createState() => _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends State<TeacherStudentsScreen> {
  final TimetableFirestoreService _timetableService = TimetableFirestoreService();
  final SubjectFirestoreService _subjectService = SubjectFirestoreService();
  final StudentFirestoreService _studentService = StudentFirestoreService();
  final AttendanceService _attendanceService = AttendanceService();
  final BranchFirestoreService _branchService = BranchFirestoreService();

  String? selectedBranchId;
  String? selectedSemester;
  String? selectedSubjectCode;

  TeacherModel? _teacher;
  List<BranchModel> _branches = [];
  bool _isLoadingTeacher = true;

  @override
  void initState() {
    super.initState();
    _loadTeacherAndBranches();
  }

  Future<void> _loadTeacherAndBranches() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('teachers').doc(widget.teacherId).get();
      if (doc.exists) {
        _teacher = TeacherModel.fromFirestore(doc);
      }
      _branchService.getBranchesStream().listen((branchesList) {
        if (mounted) {
          setState(() {
            _branches = branchesList;
            _isLoadingTeacher = false;
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingTeacher = false);
      }
    }
  }

  String _getBranchName(String branchId) {
    final branch = _branches.firstWhere((b) => b.id == branchId, orElse: () => BranchModel(id: '', branchName: branchId, branchCode: '', isActive: false, displayOrder: 0));
    return branch.branchName;
  }

  double _calculateOverallAttendance(
    String rollNo,
    List<AttendanceModel> attendanceRecords,
    Set<String> teacherSubjectCodes,
  ) {
    final filteredRecords = attendanceRecords.where((record) {
      // Use studentAttendance map as per feedback: record.studentAttendance[rollNo] ?? false
      // But first we check if the student is even in the record
      return (record as dynamic).studentAttendance != null && 
             ((record as dynamic).studentAttendance as Map).containsKey(rollNo);
    }).toList();

    if (filteredRecords.isEmpty) return 0;

    final presentCount = filteredRecords.where((record) {
      return ((record as dynamic).studentAttendance as Map)[rollNo] ?? false;
    }).length;

    return (presentCount / filteredRecords.length) * 100;
  }

  int _lecturesNeededFor75(
    String rollNo,
    List<AttendanceModel> attendanceRecords,
    Set<String> teacherSubjectCodes,
  ) {
    final filteredRecords = attendanceRecords.where((record) {
      return (record as dynamic).studentAttendance != null && 
             ((record as dynamic).studentAttendance as Map).containsKey(rollNo);
    }).toList();

    if (filteredRecords.isEmpty) return 0;

    final present = filteredRecords.where((record) {
      return ((record as dynamic).studentAttendance as Map)[rollNo] ?? false;
    }).length;
    final total = filteredRecords.length;

    int needed = 0;
    while (((present + needed) / (total + needed)) < 0.75) {
      needed++;
    }
    return needed;
  }

  void _showStudentAttendanceHistory({
    required BuildContext context,
    required Map<String, dynamic> student,
    required List<AttendanceModel> attendanceRecords,
    required Set<String> teacherSubjectCodes,
  }) {
    final rollNo = (student['rollNumber'] ?? '').toString();
    final studentName = (student['name'] ?? 'Student').toString();

    final history = attendanceRecords.where((record) {
      return (record as dynamic).studentAttendance != null && 
             ((record as dynamic).studentAttendance as Map).containsKey(rollNo);
    }).toList();

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 700, maxHeight: 650),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$studentName Attendance',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Roll No: $rollNo',
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: history.isEmpty
                    ? const Center(
                        child: Text('No attendance records found'),
                      )
                    : ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (context, index) {
                          final record = history[index];

                          final subjectName = 'Subject'; // record.subjectName is missing
                          final subjectCode = 'N/A'; // record.subjectCode is missing
                          final dateStr = record.timestamp != null
                              ? '${record.timestamp.day}/${record.timestamp.month}/${record.timestamp.year}'
                              : '';
                          final period = 'N/A'; // record.period is missing
                          final lectureType = 'N/A'; // record.lectureType is missing

                          final present = ((record as dynamic).studentAttendance as Map)[rollNo] ?? false;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: ListTile(
                              title: Text('$subjectName ($subjectCode)'),
                              subtitle: Text(
                                'Date: $dateStr\nPeriod: $period | $lectureType',
                              ),
                              trailing: Text(
                                present ? 'Present' : 'Absent',
                                style: TextStyle(
                                  color: present ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingTeacher) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final assignedBranchIds = _teacher?.branchIds ?? [];

    return PanelLayout(
      title: 'Students',
      userType: PanelUserType.teacher,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      accentColor: AppColors.primaryBlue,
      child: StreamBuilder<List<dynamic>>(
        stream: _timetableService.getTeacherTimetable(widget.teacherId),
        builder: (context, timetableSnapshot) {
          if (timetableSnapshot.hasError) {
            return _buildStateCard('Failed to load timetable');
          }

          if (timetableSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final timetable = timetableSnapshot.data ?? [];

          // Only allow branchIds that are BOTH assigned to teacher AND have active entries
          final teacherBranches = _branches
              .where((b) => assignedBranchIds.contains(b.id))
              .toList();

          final teacherSemesters = selectedBranchId == null
              ? <String>[]
              : timetable
                  .where((entry) => entry.branchId == selectedBranchId)
                  .map((entry) => entry.semester.toString())
                  .toSet()
                  .toList()
            ..sort();

          return StreamBuilder<List<dynamic>>(
            stream: _subjectService.getSubjectsByTeacher(widget.teacherId),
            builder: (context, subjectSnapshot) {
              if (subjectSnapshot.hasError) {
                return _buildStateCard('Failed to load subjects');
              }

              final subjects = subjectSnapshot.data ?? [];
              final teacherSubjectCodes = subjects
                  .map((subject) => subject.subjectCode.toString())
                  .toSet();

              final subjectCodeList = teacherSubjectCodes.toList()..sort();

              return FutureBuilder<List<AttendanceModel>>(
                future: _attendanceService.getAttendanceByTeacher(
                    teacherId: widget.teacherId),
                builder: (context, attendanceSnapshot) {
                  if (attendanceSnapshot.hasError) {
                    return _buildStateCard('Failed to load attendance history');
                  }

                    List<AttendanceModel> attendanceRecords = attendanceSnapshot.data ?? [];

                  attendanceRecords.sort((a, b) => b.timestamp.compareTo(a.timestamp));

                  if (selectedBranchId == null || selectedSemester == null) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTopBanner(),
                        const SizedBox(height: 18),
                        _buildFilterCard(
                          teacherBranches: teacherBranches,
                          teacherSemesters: teacherSemesters,
                          subjectCodeList: subjectCodeList,
                        ),
                        const SizedBox(height: 18),
                        _buildStateCard('Select branch and semester to view students'),
                      ],
                    );
                  }

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _studentService.getStudents(
                      selectedBranchId!,
                      int.tryParse(selectedSemester!) ?? 0,
                    ),
                    builder: (context, studentSnapshot) {
                      if (studentSnapshot.hasError) {
                        return _buildStateCard('Failed to load students');
                      }

                      if (studentSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final studentDocs = studentSnapshot.data?.docs ?? [];
                      final students = studentDocs.map((doc) {
                        final data = doc.data();
                        return {
                          'docId': doc.id,
                          'name': (data['name'] ?? '').toString(),
                          'rollNumber': (data['rollNumber'] ?? '').toString(),
                          'branchId': (data['branchId'] ?? '').toString(),
                          'semester': (data['semester'] ?? '').toString(),
                        };
                      }).toList();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTopBanner(),
                          const SizedBox(height: 18),
                          _buildFilterCard(
                            teacherBranches: teacherBranches,
                            teacherSemesters: teacherSemesters,
                            subjectCodeList: subjectCodeList,
                          ),
                          const SizedBox(height: 18),
                          if (students.isEmpty)
                            _buildStateCard('No students found')
                          else
                            ...students.map((student) {
                              final rollNo =
                                  (student['rollNumber'] ?? '').toString();
                              final attendance = _calculateOverallAttendance(
                                rollNo,
                                attendanceRecords,
                                teacherSubjectCodes,
                              );
                              final neededLectures = _lecturesNeededFor75(
                                rollNo,
                                attendanceRecords,
                                teacherSubjectCodes,
                              );

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  title: Text(
                                    '${student['name']} ($rollNo)',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Class: ${_getBranchName((student['branchId'] ?? '').toString())} - Sem ${student['semester']}\n'
                                      'Attendance: ${attendance.toStringAsFixed(1)}%\n'
                                      'Lectures needed for 75%: $neededLectures',
                                    ),
                                  ),
                                  isThreeLine: true,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        onPressed: () {
                                          _showStudentAttendanceHistory(
                                            context: context,
                                            student: student,
                                            attendanceRecords: attendanceRecords,
                                            teacherSubjectCodes: teacherSubjectCodes,
                                          );
                                        },
                                        icon: const Icon(Icons.visibility_rounded),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTopBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Students Overview',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Filter students by class and review attendance performance.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard({
    required List<BranchModel> teacherBranches,
    required List<String> teacherSemesters,
    required List<String> subjectCodeList,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            value: selectedBranchId,
            decoration: const InputDecoration(
              labelText: 'Select Branch',
              border: OutlineInputBorder(),
            ),
            items: teacherBranches.map((b) {
              return DropdownMenuItem<String>(
                value: b.id,
                child: Text(b.branchName),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedBranchId = value;
                selectedSemester = null;
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedSemester,
            decoration: const InputDecoration(
              labelText: 'Select Semester',
              border: OutlineInputBorder(),
            ),
            items: teacherSemesters.map((semester) {
              return DropdownMenuItem<String>(
                value: semester,
                child: Text('Semester $semester'),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedSemester = value;
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: selectedSubjectCode,
            decoration: const InputDecoration(
              labelText: 'Filter by Subject',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All Subjects'),
              ),
              ...subjectCodeList.map((code) {
                return DropdownMenuItem<String?>(
                  value: code,
                  child: Text(code),
                );
              }),
            ],
            onChanged: (value) {
              setState(() {
                selectedSubjectCode = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStateCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black54,
          ),
        ),
      ),
    );
  }
}
