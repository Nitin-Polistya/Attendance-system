import 'package:flutter/material.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/models/timetable_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';

class StudentTimetableScreen extends StatefulWidget {
  final StudentModel student;

  const StudentTimetableScreen({
    super.key,
    required this.student,
  });

  @override
  State<StudentTimetableScreen> createState() => _StudentTimetableScreenState();
}

class _StudentTimetableScreenState extends State<StudentTimetableScreen> {
  final BranchFirestoreService _branchService = BranchFirestoreService();
  List<BranchModel> _branches = [];

  @override
  void initState() {
    super.initState();
    _loadBranches();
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

  Map<String, List<TimetableModel>> _groupByDay(List<TimetableModel> entries) {
    final Map<String, List<TimetableModel>> grouped = {};

    for (final entry in entries) {
      grouped.putIfAbsent(entry.day, () => []);
      grouped[entry.day]!.add(entry);
    }

    for (final key in grouped.keys) {
      grouped[key]!.sort((a, b) => a.period.compareTo(b.period));
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final timetableService = TimetableFirestoreService();
    final branchName = _getBranchName(widget.student.branchId);

    const orderedDays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'Class Timetable',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<List<TimetableModel>>(
          stream: timetableService.getClassTimetable(
            widget.student.branchId,
            widget.student.semester.toString(),
          ),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final timetable = snapshot.data ?? [];
            final grouped = _groupByDay(timetable);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'My Class Timetable',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$branchName • Semester ${widget.student.semester}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total slots: ${timetable.length}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (timetable.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No timetable found',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    )
                  else
                    ...orderedDays
                        .where((day) => grouped.containsKey(day))
                        .map((day) {
                      final dayEntries = grouped[day]!;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            day,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...dayEntries.map((entry) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor:
                                        AppColors.accentOrange.withOpacity(0.12),
                                    child: Text(
                                      'P${entry.period}',
                                      style: const TextStyle(
                                        color: AppColors.accentOrange,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry.subjectName,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Code: ${entry.subjectCode}',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            color: Colors.black54,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            _buildChip(
                                              Icons.person_rounded,
                                              entry.teacherName.isEmpty
                                                  ? 'Teacher not assigned'
                                                  : entry.teacherName,
                                            ),
                                            _buildChip(
                                              Icons.class_rounded,
                                              entry.lectureType.isEmpty
                                                  ? 'Lecture'
                                                  : entry.lectureType,
                                            ),
                                            _buildChip(
                                              Icons.meeting_room_rounded,
                                              entry.room.isEmpty
                                                  ? 'Room N/A'
                                                  : entry.room,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                        ],
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static Widget _buildChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.black54),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
