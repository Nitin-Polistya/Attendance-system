import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:demo_app/models/timetable_model.dart';
import 'package:demo_app/models/attendance_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/attendance_service.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/student_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/widgets/panel_layout.dart';

class TeacherAttendenceScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final TimetableModel? initialTimetableEntry;

  const TeacherAttendenceScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
    this.initialTimetableEntry,
  });

  @override
  State<TeacherAttendenceScreen> createState() => _TeacherAttendenceScreenState();
}

class _TeacherAttendenceScreenState extends State<TeacherAttendenceScreen> {
  final TimetableFirestoreService _timetableService = TimetableFirestoreService();
  final StudentFirestoreService _studentService = StudentFirestoreService();
  final AttendanceService _attendanceService = AttendanceService();
  final BranchFirestoreService _branchService = BranchFirestoreService();

  late final Stream<List<TimetableModel>> _timetableStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _studentsStream;

  TimetableModel? _selectedEntry;
  final Map<String, bool> _attendanceMap = {};
  List<BranchModel> _branches = [];

  bool _loadingSavedAttendance = false;
  bool _savingAttendance = false;
  bool _didAutoSelectTodaySlot = false;

  DateTime _selectedDate = DateTime.now();

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_selectedDate);
  String get _selectedDay => DateFormat('EEEE').format(_selectedDate);

  @override
  void initState() {
    super.initState();
    _loadBranches();
    _timetableStream = _timetableService.getTeacherTimetable(widget.teacherId);
    _selectedEntry = widget.initialTimetableEntry;

    if (_selectedEntry != null) {
      _studentsStream = _buildStudentsStream(_selectedEntry!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadExistingAttendanceIfPossible();
      });
    }
  }

  void _loadBranches() {
    _branchService.getBranchesStream().listen((branchesList) {
      if (mounted) {
        setState(() {
          _branches = branchesList;
        });
      }
    });
  }

  String _getBranchName(String branchId) {
    final branch = _branches.firstWhere((b) => b.id == branchId, orElse: () => BranchModel(id: '', branchName: branchId, branchCode: '', isActive: false, displayOrder: 0));
    return branch.branchName;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _buildStudentsStream(
    TimetableModel entry,
  ) {
    return _studentService.getStudents(
      entry.branchId,
      int.tryParse(entry.semester.toString()) ?? 0,
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
      await _loadExistingAttendanceIfPossible();
    }
  }

  Future<void> _selectEntry(TimetableModel entry) async {
    setState(() {
      _selectedEntry = entry;
      _studentsStream = _buildStudentsStream(entry);
      _attendanceMap.clear();
    });

    await _loadExistingAttendanceIfPossible();
  }

  Future<void> _loadExistingAttendanceIfPossible() async {
    final entry = _selectedEntry;
    if (entry == null) return;

    setState(() => _loadingSavedAttendance = true);

    try {
      final existing = await _attendanceService.getLectureAttendance(
        branchId: entry.branchId,
        semesterId: entry.semester.toString(),
        subjectId: entry.subjectId,
        lectureId: _generateLectureId(entry),
      );

      if (!mounted) return;

      setState(() {
        _attendanceMap.clear();
        for (final item in existing) {
          _attendanceMap[item.studentId] = item.isPresent;
        }
      });
    } finally {
      if (mounted) {
        setState(() => _loadingSavedAttendance = false);
      }
    }
  }

  String _generateLectureId(TimetableModel entry) {
    final dateStr = _formattedDate;
    return 'lec_${entry.subjectId}_p${entry.period}_$dateStr';
  }

  Future<void> _saveAttendance(List<Map<String, dynamic>> students) async {
    final entry = _selectedEntry;

    if (entry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a timetable slot first')),
      );
      return;
    }

    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No students found for this class')),
      );
      return;
    }

    final Map<String, bool> attendanceData = {};
    for (final student in students) {
      final rollNo = (student['rollNo'] ?? '').toString();
      if (rollNo.isEmpty) continue;
      attendanceData[rollNo] = _attendanceMap[rollNo] ?? true;
    }

    setState(() => _savingAttendance = true);

    try {
      await _attendanceService.markAttendanceForLecture(
        branchId: entry.branchId,
        semesterId: entry.semester.toString(),
        subjectId: entry.subjectId,
        lectureId: _generateLectureId(entry),
        teacherId: widget.teacherId,
        attendanceMap: attendanceData,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance saved successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save attendance: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _savingAttendance = false);
      }
    }
  }

  void _markAll(List<Map<String, dynamic>> students, bool value) {
    setState(() {
      for (final student in students) {
        final rollNo = (student['rollNo'] ?? '').toString();
        if (rollNo.isNotEmpty) {
          _attendanceMap[rollNo] = value;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PanelLayout(
      title: 'Mark Attendance',
      userType: PanelUserType.teacher,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      accentColor: AppColors.primaryBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopCard(),
          const SizedBox(height: 16),
          StreamBuilder<List<TimetableModel>>(
            stream: _timetableStream,
            builder: (context, timetableSnapshot) {
              if (timetableSnapshot.hasError) {
                return _buildErrorCard('Failed to load timetable');
              }

              if (timetableSnapshot.connectionState == ConnectionState.waiting &&
                  _selectedEntry == null) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final timetable = timetableSnapshot.data ?? [];
              final dayWiseTimetable = timetable
                  .where((e) => e.day.toLowerCase() == _selectedDay.toLowerCase())
                  .toList()
                ..sort((a, b) => a.period.compareTo(b.period));

              if (!_didAutoSelectTodaySlot &&
                  _selectedEntry == null &&
                  dayWiseTimetable.isNotEmpty) {
                _didAutoSelectTodaySlot = true;
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  await _selectEntry(dayWiseTimetable.first);
                });
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSelectionArea(dayWiseTimetable),
                  const SizedBox(height: 16),
                  if (_selectedEntry == null || _studentsStream == null)
                    _buildInfoCard('No timetable slot available for $_selectedDay')
                  else
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _studentsStream,
                      builder: (context, studentSnapshot) {
                        if (studentSnapshot.hasError) {
                          return _buildErrorCard('Failed to load students');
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

                        final docs = studentSnapshot.data?.docs ?? [];
                        final students = docs.map((doc) {
                          final data = doc.data();
                          return {
                            'docId': doc.id,
                            'rollNo': (data['rollNumber'] ?? '').toString(),
                            'name': (data['name'] ?? '').toString(),
                            'branchId': (data['branchId'] ?? '').toString(),
                            'semester': data['semester'],
                          };
                        }).toList();

                        for (final student in students) {
                          final rollNo = (student['rollNo'] ?? '').toString();
                          if (rollNo.isNotEmpty &&
                              !_attendanceMap.containsKey(rollNo)) {
                            _attendanceMap[rollNo] = true;
                          }
                        }

                        return _buildStudentList(students);
                      },
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTopCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Take Attendance',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select date, choose a class slot, and mark students present or absent.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildTopInfoChip(
                icon: Icons.calendar_today_rounded,
                label: _formattedDate,
                onTap: _pickDate,
              ),
              _buildTopInfoChip(
                icon: Icons.today_rounded,
                label: _selectedDay,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopInfoChip({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: child,
    );
  }

  Widget _buildSelectionArea(List<TimetableModel> dayWiseTimetable) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Today\'s Slots',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (dayWiseTimetable.isEmpty)
            const Text(
              'No classes assigned for selected day.',
              style: TextStyle(color: Colors.black54),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: dayWiseTimetable.map((entry) {
                final selected = _selectedEntry?.id == entry.id;
                return InkWell(
                  onTap: () => _selectEntry(entry),
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(14),
                    width: 260,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primaryBlue.withOpacity(0.08)
                          : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryBlue
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Period ${entry.period}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.primaryBlue
                                : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.subjectName,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_getBranchName(entry.branchId)} • Sem ${entry.semester}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${entry.subjectCode} • ${entry.lectureType}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          if (_selectedEntry != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accentOrange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Selected: ${_selectedEntry!.subjectName} • ${_getBranchName(_selectedEntry!.branchId)} • Sem ${_selectedEntry!.semester} • Period ${_selectedEntry!.period}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentOrange,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStudentList(List<Map<String, dynamic>> students) {
    final entry = _selectedEntry;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Student Attendance',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_loadingSavedAttendance)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${students.length} students • ${_getBranchName(entry?.branchId ?? '')} • Sem ${entry?.semester ?? '-'}',
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () => _markAll(students, true),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Mark All Present'),
              ),
              OutlinedButton.icon(
                onPressed: () => _markAll(students, false),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Mark All Absent'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (students.isEmpty)
            _buildInfoCard('No students found for this class')
          else
            ListView.builder(
              itemCount: students.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final student = students[index];
                final rollNo = (student['rollNo'] ?? '').toString();
                final name = (student['name'] ?? '').toString();
                final isPresent = _attendanceMap[rollNo] ?? true;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: isPresent
                            ? Colors.green.withOpacity(0.12)
                            : Colors.red.withOpacity(0.12),
                        child: Icon(
                          isPresent ? Icons.check_rounded : Icons.close_rounded,
                          color: isPresent ? Colors.green : Colors.red,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? 'Unnamed Student' : name,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Roll No: $rollNo',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isPresent,
                        activeThumbColor: Colors.green,
                        onChanged: (value) {
                          setState(() {
                            _attendanceMap[rollNo] = value;
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _savingAttendance ? null : () => _saveAttendance(students),
              icon: _savingAttendance
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(_savingAttendance ? 'Saving...' : 'Save Attendance'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15.5,
            color: Colors.black54,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
