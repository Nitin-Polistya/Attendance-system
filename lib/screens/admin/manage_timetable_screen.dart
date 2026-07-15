import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/subject_model.dart';
import 'package:demo_app/models/timetable_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/utils/college_config.dart';

class ManageTimetableContent extends StatefulWidget {
  const ManageTimetableContent({super.key});

  @override
  State<ManageTimetableContent> createState() => _ManageTimetableContentState();
}

class _ManageTimetableContentState extends State<ManageTimetableContent> {
  String? selectedBranchId;
  String? selectedSemester;
  String? selectedDay;
  int? selectedPeriod;
  String? selectedLectureType;
  _SubjectOption? selectedSubject;

  final _roomController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TimetableFirestoreService _timetableService = TimetableFirestoreService();
  final BranchFirestoreService _branchService = BranchFirestoreService();

  List<BranchModel> _branches = [];
  final semesters = CollegeConfig.semesters;
  final days = CollegeConfig.days;
  final periods = CollegeConfig.periods;
  final lectureTypes = CollegeConfig.lectureTypes;

  bool _isSaving = false;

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

  void _clearForm() {
    selectedBranchId = null;
    selectedSemester = null;
    selectedDay = null;
    selectedPeriod = null;
    selectedLectureType = null;
    selectedSubject = null;
    _roomController.clear();
  }

  Stream<List<_SubjectOption>> _subjectsStream() {
    return _firestore
        .collection('subjects')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();

            final subject = SubjectModel(
              id: doc.id,
              subjectCode: (data['subjectCode'] ?? '').toString(),
              subjectName: (data['subjectName'] ?? '').toString(),
              branchId: (data['branchId'] ?? '').toString(),
              semester: (data['semester'] ?? '').toString(),
              teacherId: (data['teacherId'] ?? '').toString(),
              teacherName: (data['teacherName'] ?? '').toString(),
            );

            return _SubjectOption(
              subject: subject,
            );
          }).toList(),
        );
  }

  List<_SubjectOption> _filteredSubjects(List<_SubjectOption> allSubjects) {
    if (selectedBranchId == null || selectedSemester == null) return [];
    return allSubjects
        .where(
          (item) =>
              item.subject.branchId == selectedBranchId &&
              item.subject.semester == selectedSemester,
        )
        .toList();
  }

  void _showTimetableDialog({
    TimetableModel? entry,
    List<_SubjectOption> allSubjects = const [],
  }) {
    if (entry != null) {
      selectedBranchId = entry.branchId.isEmpty ? null : entry.branchId;
      selectedSemester = entry.semester;
      selectedDay = entry.day;
      selectedPeriod = entry.period;
      selectedLectureType = entry.lectureType;
      _roomController.text = entry.room;

      try {
        selectedSubject = allSubjects.firstWhere(
          (sub) => sub.subject.id == entry.subjectId,
        );
      } catch (_) {
        selectedSubject = null;
      }
    } else {
      _clearForm();
    }

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            entry == null ? 'Add Timetable Entry' : 'Edit Timetable Entry',
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedBranchId,
                      decoration: const InputDecoration(
                        labelText: 'Branch',
                        border: OutlineInputBorder(),
                      ),
                      items: _branches.where((b) => b.isActive).map((b) {
                        return DropdownMenuItem<String>(
                          value: b.id,
                          child: Text(b.branchName),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedBranchId = value;
                          selectedSubject = null;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Select branch';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedSemester,
                      decoration: const InputDecoration(
                        labelText: 'Semester',
                        border: OutlineInputBorder(),
                      ),
                      items: semesters.map((semester) {
                        return DropdownMenuItem<String>(
                          value: semester,
                          child: Text('Semester $semester'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSemester = value;
                          selectedSubject = null;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Select semester';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDay,
                      decoration: const InputDecoration(
                        labelText: 'Day',
                        border: OutlineInputBorder(),
                      ),
                      items: days.map((day) {
                        return DropdownMenuItem<String>(
                          value: day,
                          child: Text(day),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedDay = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Select day';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedPeriod,
                      decoration: const InputDecoration(
                        labelText: 'Period',
                        border: OutlineInputBorder(),
                      ),
                      items: periods.map((period) {
                        return DropdownMenuItem<int>(
                          value: period,
                          child: Text('Period $period'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedPeriod = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Select period';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedLectureType,
                      decoration: const InputDecoration(
                        labelText: 'Lecture Type',
                        border: OutlineInputBorder(),
                      ),
                      items: lectureTypes.map((type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedLectureType = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Select lecture type';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<_SubjectOption>(
                      value: selectedSubject,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        border: OutlineInputBorder(),
                      ),
                      items: _filteredSubjects(allSubjects).map((item) {
                        return DropdownMenuItem<_SubjectOption>(
                          value: item,
                          child: Text(
                            '${item.subject.subjectName} (${item.subject.subjectCode})',
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSubject = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Select subject';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter room';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isSaving
                  ? null
                  : () {
                      Navigator.pop(context);
                      _clearForm();
                    },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;

                      setState(() => _isSaving = true);

                      try {
                        final teacherConflict =
                            await _timetableService.hasTeacherConflict(
                          teacherId: selectedSubject!.subject.teacherId,
                          day: selectedDay!,
                          periodNumber: selectedPeriod!,
                          excludeDocId: entry?.id,
                        );

                        if (teacherConflict) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Teacher already assigned in this period',
                              ),
                            ),
                          );
                          return;
                        }

                        final classConflict =
                            await _timetableService.hasClassConflict(
                          branchId: selectedBranchId!,
                          semester: selectedSemester!,
                          day: selectedDay!,
                          periodNumber: selectedPeriod!,
                          excludeDocId: entry?.id,
                        );

                        if (classConflict) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Class already has another subject in this period',
                              ),
                            ),
                          );
                          return;
                        }

                        if (entry == null) {
                          await _timetableService.addTimetableEntry(
                            branchId: selectedBranchId!,
                            semester: selectedSemester!,
                            day: selectedDay!,
                            periodNumber: selectedPeriod!,
                            lectureType: selectedLectureType!,
                            room: _roomController.text.trim(),
                            subjectId: selectedSubject!.subject.id,
                            subjectCode: selectedSubject!.subject.subjectCode,
                            subjectName: selectedSubject!.subject.subjectName,
                            teacherId: selectedSubject!.subject.teacherId,
                            teacherName: selectedSubject!.subject.teacherName,
                          );
                        } else {
                          await _timetableService.updateTimetableEntry(
                            docId: entry.id,
                            branchId: selectedBranchId!,
                            semester: selectedSemester!,
                            day: selectedDay!,
                            periodNumber: selectedPeriod!,
                            lectureType: selectedLectureType!,
                            room: _roomController.text.trim(),
                            subjectId: selectedSubject!.subject.id,
                            subjectCode: selectedSubject!.subject.subjectCode,
                            subjectName: selectedSubject!.subject.subjectName,
                            teacherId: selectedSubject!.subject.teacherId,
                            teacherName: selectedSubject!.subject.teacherName,
                          );
                        }

                        if (!mounted) return;
                        Navigator.pop(context);
                        _clearForm();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              entry == null
                                  ? 'Timetable entry added successfully'
                                  : 'Timetable entry updated successfully',
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Operation failed: $e')),
                        );
                      } finally {
                        if (mounted) {
                          setState(() => _isSaving = false);
                        }
                      }
                    },
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(entry == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteEntry(String id) async {
    try {
      await _timetableService.deleteTimetableEntry(id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable entry deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  Widget _buildTopStat({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.045),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(
            color: Colors.black.withOpacity(0.04),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withOpacity(0.12),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<_SubjectOption>>(
      stream: _subjectsStream(),
      builder: (context, subjectSnapshot) {
        final allSubjects = subjectSnapshot.data ?? [];

        return StreamBuilder<List<TimetableModel>>(
          stream: _timetableService.getTeacherTimetable(),
          builder: (context, timetableSnapshot) {
            final timetable = timetableSnapshot.data ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Manage Timetable',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: subjectSnapshot.connectionState ==
                                ConnectionState.waiting
                            ? null
                            : () => _showTimetableDialog(
                                  allSubjects: allSubjects,
                                ),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Entry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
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
                          'Timetable Management',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Create and manage branch, semester, subject and room schedule entries.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _buildTopStat(
                        title: 'Total Entries',
                        value: timetable.length.toString(),
                        icon: Icons.schedule_rounded,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 12),
                      _buildTopStat(
                        title: 'Subjects Linked',
                        value: allSubjects.length.toString(),
                        icon: Icons.menu_book_rounded,
                        color: AppColors.accentOrange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Timetable Entries',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (timetableSnapshot.connectionState == ConnectionState.waiting)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (timetableSnapshot.hasError)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Text(
                          'Error: ${timetableSnapshot.error}',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    )
                  else if (timetable.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(
                        child: Text(
                          'No timetable entries available',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: timetable.length,
                      itemBuilder: (context, index) {
                        final entry = timetable[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text('${entry.subjectName} (${entry.subjectCode})'),
                            subtitle: Text(
                              '${_getBranchName(entry.branchId)} - Sem ${entry.semester}\n'
                              '${entry.day} | Period ${entry.period} | ${entry.lectureType}\n'
                              'Teacher: ${entry.teacherName} | Room: ${entry.room}',
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: () => _showTimetableDialog(
                                    entry: entry,
                                    allSubjects: allSubjects,
                                  ),
                                  icon: const Icon(Icons.edit),
                                ),
                                IconButton(
                                  onPressed: () => _deleteEntry(entry.id),
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SubjectOption {
  final SubjectModel subject;

  const _SubjectOption({
    required this.subject,
  });
}
