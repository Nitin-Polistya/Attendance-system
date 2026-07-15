import 'package:flutter/material.dart';
import 'package:demo_app/models/timetable_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/widgets/panel_layout.dart';
import 'package:demo_app/screens/teacher/teacher_attendence_screen.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';

class TeacherTimetableScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherTimetableScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherTimetableScreen> createState() => _TeacherTimetableScreenState();
}

class _TeacherTimetableScreenState extends State<TeacherTimetableScreen> {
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

    final orderedDays = const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];

    return PanelLayout(
      title: 'My Timetable',
      userType: PanelUserType.teacher,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      accentColor: AppColors.primaryBlue,
      child: StreamBuilder<List<TimetableModel>>(
        stream: timetableService.getTeacherTimetable(widget.teacherId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final timetable = snapshot.data ?? [];
          final grouped = _groupByDay(timetable);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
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
                      'Teaching Timetable',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Open any period directly to take attendance.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (timetable.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Text(
                      'No timetable assigned',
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
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...dayEntries.map((entry) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor:
                                        AppColors.primaryBlue.withOpacity(0.12),
                                    child: Text(
                                      'P${entry.period}',
                                      style: const TextStyle(
                                        color: AppColors.primaryBlue,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${entry.subjectName} (${entry.subjectCode})',
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${_getBranchName(entry.branchId)} - Sem ${entry.semester} | ${entry.lectureType}',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Room: ${entry.room}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => TeacherAttendenceScreen(
                                          teacherId: widget.teacherId,
                                          teacherName: widget.teacherName,
                                          initialTimetableEntry: entry,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.how_to_reg_rounded),
                                  label: const Text('Take Attendance'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accentOrange,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 10),
                    ],
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
