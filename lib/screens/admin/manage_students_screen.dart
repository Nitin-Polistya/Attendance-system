import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/utils/college_config.dart';

class ManageStudentsContent extends StatefulWidget {
  const ManageStudentsContent({super.key});

  @override
  State<ManageStudentsContent> createState() => _ManageStudentsContentState();
}

class _ManageStudentsContentState extends State<ManageStudentsContent> {
  final _nameController = TextEditingController();
  final _rollNoController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final BranchFirestoreService _branchService = BranchFirestoreService();

  String? selectedBranchId;
  String? selectedSemester;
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

  @override
  void dispose() {
    _nameController.dispose();
    _rollNoController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _clearForm() {
    _nameController.clear();
    _rollNoController.clear();
    _emailController.clear();
    _phoneController.clear();
    selectedBranchId = null;
    selectedSemester = null;
  }

  StudentModel _studentFromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudentModel.fromLegacyMap(
      Map<String, Object?>.from(data),
      documentId: doc.id,
    );
  }

  Future<void> _saveStudentToFirestore({StudentModel? student}) async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedBranchId == null || selectedSemester == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select branch and semester")),
      );
      return;
    }

    final semesterNumber = int.tryParse(selectedSemester!.trim());
    if (semesterNumber == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Semester must be numeric")));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final rollNo = _rollNoController.text.trim();
      final docId = (student != null && student.id.isNotEmpty)
          ? student.id
          : 'student_$rollNo';

      final data = {
        'name': _nameController.text.trim(),
        'rollNumber': rollNo,
        'branchId': selectedBranchId,
        'semester': semesterNumber,
        'classKey': "${selectedBranchId}_$selectedSemester",
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (student == null) {
        await _firestore.collection('students').doc(docId).set({
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('students').doc(docId).update(data);
      }

      if (!mounted) return;

      Navigator.pop(context);
      _clearForm();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            student == null
                ? "Student added successfully"
                : "Student updated successfully",
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed: $e")));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteStudent(String id) async {
    try {
      await _firestore.collection('students').doc(id).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Student deleted successfully")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Delete failed: $e")));
    }
  }

  void _showStudentDialog({StudentModel? student}) {
    if (student != null) {
      _nameController.text = student.name;
      _rollNoController.text = student.rollNo;
      _emailController.text = student.email;
      _phoneController.text = student.phone;
      selectedBranchId = student.branchId.isEmpty ? null : student.branchId;
      selectedSemester = student.semester.toString();
    } else {
      _clearForm();
    }

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, dialogSetState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(student == null ? "Add Student" : "Edit Student"),
            content: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _input(
                      _nameController,
                      "Student Name",
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Enter student name";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _input(
                      _rollNoController,
                      "Roll No",
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Enter roll number";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedBranchId,
                      decoration: const InputDecoration(
                        labelText: "Branch",
                        border: OutlineInputBorder(),
                      ),
                      items: _branches.where((b) => b.isActive).map((b) {
                        return DropdownMenuItem<String>(
                          value: b.id,
                          child: Text(b.branchName),
                        );
                      }).toList(),
                      onChanged: (v) {
                        dialogSetState(() => selectedBranchId = v);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Select branch";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedSemester,
                      decoration: const InputDecoration(
                        labelText: "Semester",
                        border: OutlineInputBorder(),
                      ),
                      items: semesters
                          .map(
                            (e) => DropdownMenuItem<String>(
                              value: e,
                              child: Text("Semester $e"),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        dialogSetState(() => selectedSemester = v);
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Select semester";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _input(
                      _emailController,
                      "Email",
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Enter email";
                        }
                        if (!value.contains('@')) {
                          return "Enter valid email";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _input(
                      _phoneController,
                      "Phone",
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Enter phone number";
                        }
                        if (value.trim().length < 10) {
                          return "Enter valid phone number";
                        }
                        return null;
                      },
                    ),
                  ],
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
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isSaving
                    ? null
                    : () async {
                        await _saveStudentToFirestore(student: student);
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
                    : Text(student == null ? "Add" : "Update"),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _input(
    TextEditingController c,
    String label, {
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: c,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Manage Students",
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showStudentDialog(),
                icon: const Icon(Icons.add),
                label: const Text("Add Student"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('students')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                );
              }

              final docs = snapshot.data?.docs ?? [];
              final students = docs.map(_studentFromDoc).toList();

              if (students.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Text(
                      "No students available",
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  ),
                );
              }

              return Column(
                children: students.map((student) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text("${student.name} (${student.rollNo})"),
                      subtitle: Text(
                        "Branch: ${_getBranchName(student.branchId)} | Semester: ${student.semester}\n"
                        "Email: ${student.email}\n"
                        "Phone: ${student.phone}",
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () =>
                                _showStudentDialog(student: student),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteStudent(student.id),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
