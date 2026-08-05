import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/subject_model.dart';
import 'package:demo_app/models/teacher_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/subject_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/utils/college_config.dart';

class ManageSubjectsContent extends StatefulWidget {
  const ManageSubjectsContent({super.key});

  @override
  State<ManageSubjectsContent> createState() => _ManageSubjectsContentState();
}

class _ManageSubjectsContentState extends State<ManageSubjectsContent> {
  final _subjectCodeController = TextEditingController();
  final _subjectNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  final SubjectFirestoreService _subjectService = SubjectFirestoreService();
  final BranchFirestoreService _branchService = BranchFirestoreService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? selectedBranchId;
  String? selectedSemester;
  TeacherModel? selectedTeacher;
  bool _isSaving = false;

  List<BranchModel> _branches = [];
  final semesters = CollegeConfig.semesters;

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
    final branch = _branches.firstWhere(
      (b) => b.id == branchId,
      orElse: () => BranchModel(
        id: '',
        branchName: branchId,
        branchCode: '',
        isActive: false,
        displayOrder: 0,
      ),
    );
    return branch.branchName;
  }

  void _clearForm() {
    _subjectCodeController.clear();
    _subjectNameController.clear();
    selectedBranchId = null;
    selectedSemester = null;
    selectedTeacher = null;
  }

  Stream<List<TeacherModel>> _teachersStream() {
    return _firestore
        .collection('teachers')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => TeacherModel.fromFirestore(doc))
              .toList(),
        );
  }

  void _showSubjectDialog({
    SubjectModel? subject,
    List<TeacherModel> teachers = const [],
  }) {
    if (subject != null) {
      _subjectCodeController.text = subject.subjectCode;
      _subjectNameController.text = subject.subjectName;
      selectedBranchId = subject.branchId.isEmpty ? null : subject.branchId;
      selectedSemester = subject.semester.toString();

      try {
        selectedTeacher = teachers.firstWhere(
          (teacher) => teacher.id == subject.teacherId,
        );
      } catch (_) {
        selectedTeacher = null;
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
          title: Text(subject == null ? 'Add Subject' : 'Edit Subject'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _subjectCodeController,
                      decoration: const InputDecoration(
                        labelText: 'Subject Code',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter subject code';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _subjectNameController,
                      decoration: const InputDecoration(
                        labelText: 'Subject Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter subject name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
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
                      items: semesters.map((sem) {
                        return DropdownMenuItem<String>(
                          value: sem,
                          child: Text('Semester $sem'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedSemester = value;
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
                    DropdownButtonFormField<TeacherModel>(
                      value: selectedTeacher,
                      decoration: const InputDecoration(
                        labelText: 'Teacher',
                        border: OutlineInputBorder(),
                      ),
                      items: teachers.map((teacher) {
                        return DropdownMenuItem<TeacherModel>(
                          value: teacher,
                          child: Text('${teacher.name} (${teacher.id})'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedTeacher = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Select teacher';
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
                        if (subject == null) {
                          await _subjectService.addSubject(
                            subjectCode: _subjectCodeController.text.trim(),
                            subjectName: _subjectNameController.text.trim(),
                            branchId: selectedBranchId!,
                            semester: selectedSemester!,
                            teacherId: selectedTeacher!.id,
                            teacherName: selectedTeacher!.name,
                          );
                        } else {
                          await _subjectService.updateSubject(
                            docId: subject.id,
                            subjectCode: _subjectCodeController.text.trim(),
                            subjectName: _subjectNameController.text.trim(),
                            branchId: selectedBranchId!,
                            semester: selectedSemester!,
                            teacherId: selectedTeacher!.id,
                            teacherName: selectedTeacher!.name,
                          );
                        }

                        if (!mounted) return;
                        Navigator.pop(context);
                        _clearForm();

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              subject == null
                                  ? 'Subject added successfully'
                                  : 'Subject updated successfully',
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
                  : Text(subject == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSubject(String id) async {
    try {
      await _subjectService.deleteSubject(id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subject deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TeacherModel>>(
      stream: _teachersStream(),
      builder: (context, teacherSnapshot) {
        final teachers = teacherSnapshot.data ?? [];

        return StreamBuilder<List<SubjectModel>>(
          stream: _subjectService.getSubjectsByTeacher(),
          builder: (context, subjectSnapshot) {
            final subjects = subjectSnapshot.data ?? [];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Manage Subjects',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed:
                            teacherSnapshot.connectionState ==
                                ConnectionState.waiting
                            ? null
                            : () => _showSubjectDialog(teachers: teachers),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Subject'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (subjectSnapshot.connectionState ==
                      ConnectionState.waiting)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(child: CircularProgressIndicator()),
                    )
                  else if (subjectSnapshot.hasError)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Text(
                          'Error: ${subjectSnapshot.error}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    )
                  else if (subjects.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(
                        child: Text(
                          'No subjects available',
                          style: TextStyle(fontSize: 16, color: Colors.black54),
                        ),
                      ),
                    )
                  else
                    ...subjects.map(
                      (subject) => Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(
                            '${subject.subjectName} (${subject.subjectCode})',
                          ),
                          subtitle: Text(
                            'Branch: ${_getBranchName(subject.branchId)} | Semester: ${subject.semester}\n'
                            'Teacher: ${subject.teacherName}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () => _showSubjectDialog(
                                  subject: subject,
                                  teachers: teachers,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => _deleteSubject(subject.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _subjectCodeController.dispose();
    _subjectNameController.dispose();
    super.dispose();
  }
}
