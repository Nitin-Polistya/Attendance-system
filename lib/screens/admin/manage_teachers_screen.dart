import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/teacher_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';

class ManageTeachersContent extends StatefulWidget {
  const ManageTeachersContent({super.key});

  @override
  State<ManageTeachersContent> createState() => _ManageTeachersContentState();
}

class _ManageTeachersContentState extends State<ManageTeachersContent> {
  final _nameController = TextEditingController();
  final _teacherIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final BranchFirestoreService _branchService = BranchFirestoreService();

  CollectionReference<Map<String, dynamic>> get _teachersRef =>
      _firestore.collection('teachers');

  CollectionReference<Map<String, dynamic>> get _subjectsRef =>
      _firestore.collection('subjects');

  CollectionReference<Map<String, dynamic>> get _timetableRef =>
      _firestore.collection('timetable');

  List<String> _selectedBranches = [];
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

  void _clearControllers() {
    _nameController.clear();
    _teacherIdController.clear();
    _emailController.clear();
    _phoneController.clear();
    _selectedBranches = [];
  }

  Future<List<String>> _teacherSubjects(String teacherId) async {
    final snapshot = await _subjectsRef.where('teacherId', isEqualTo: teacherId).get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final subjectName = (data['subjectName'] ?? '').toString();
      final subjectCode = (data['subjectCode'] ?? '').toString();
      return '$subjectName ($subjectCode)';
    }).toList();
  }

  Future<int> _getAssignedSubjectsCount() async {
    final snapshot = await _subjectsRef.get();
    return snapshot.docs.length;
  }

  void _showTeacherDialog({TeacherModel? teacher}) {
    if (teacher != null) {
      _nameController.text = teacher.name;
      _teacherIdController.text = teacher.id;
      _emailController.text = teacher.email;
      _phoneController.text = teacher.phone;
      _selectedBranches = List<String>.from(teacher.branchIds);
    } else {
      _clearControllers();
    }

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(teacher == null ? 'Add Teacher' : 'Edit Teacher'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTextField(
                      controller: _nameController,
                      label: 'Teacher Name',
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter teacher name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _teacherIdController,
                      label: 'Teacher ID',
                      icon: Icons.badge_outlined,
                      enabled: teacher == null,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter teacher ID';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _emailController,
                      label: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter email';
                        }
                        if (!value.contains('@')) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'Phone',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter phone';
                        }
                        if (value.trim().length < 10) {
                          return 'Enter valid phone number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Branches',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: _branches.where((b) => b.isActive).map((b) {
                          final code = b.id;
                          final label = b.branchName;

                          return CheckboxListTile(
                            value: _selectedBranches.contains(code),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(label),
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (checked) {
                              setDialogState(() {
                                if (checked == true) {
                                  if (!_selectedBranches.contains(code)) {
                                    _selectedBranches.add(code);
                                  }
                                } else {
                                  _selectedBranches.remove(code);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    if (_selectedBranches.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Please select at least one branch',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _clearControllers();
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;

                if (_selectedBranches.isEmpty) {
                  setDialogState(() {});
                  return;
                }

                final name = _nameController.text.trim();
                final teacherId = _teacherIdController.text.trim();
                final email = _emailController.text.trim();
                final phone = _phoneController.text.trim();

                try {
                  if (teacher == null) {
                    final duplicate = await _teachersRef
                        .where('id', isEqualTo: teacherId)
                        .limit(1)
                        .get();

                    if (duplicate.docs.isNotEmpty) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Teacher ID already exists'),
                        ),
                      );
                      return;
                    }

                    await _teachersRef.doc(teacherId).set({
                      'id': teacherId,
                      'name': name,
                      'email': email,
                      'phone': phone,
                      'branchIds': _selectedBranches,
                      'subjects': <String>[],
                      'isActive': true,
                      'createdAt': FieldValue.serverTimestamp(),
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                  } else {
                    await _teachersRef.doc(teacher.id).update({
                      'name': name,
                      'email': email,
                      'phone': phone,
                      'branchIds': _selectedBranches,
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                  }

                  if (!mounted) return;
                  _clearControllers();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        teacher == null
                            ? 'Teacher added successfully'
                            : 'Teacher updated successfully',
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Operation failed: $e'),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(teacher == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteTeacher(TeacherModel teacher) async {
    try {
      final assignedSubjects = await _subjectsRef
          .where('teacherId', isEqualTo: teacher.id)
          .get();

      final assignedTimetable = await _timetableRef
          .where('teacherId', isEqualTo: teacher.id)
          .get();

      if (assignedSubjects.docs.isNotEmpty || assignedTimetable.docs.isNotEmpty) {
        if (!mounted) return;

        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text('Cannot Delete Teacher'),
            content: Text(
              'This teacher is still assigned to ${assignedSubjects.docs.length} subject(s) '
              'and ${assignedTimetable.docs.length} timetable entr${assignedTimetable.docs.length == 1 ? 'y' : 'ies'}.\n\n'
              'Please reassign or delete those records first.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Delete Teacher'),
          content: Text('Are you sure you want to delete ${teacher.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await _teachersRef.doc(teacher.id).delete();

                  if (!mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Teacher deleted successfully'),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Delete failed: $e'),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete check failed: $e'),
        ),
      );
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget _buildTeacherCard(TeacherModel teacher) {
    return FutureBuilder<List<String>>(
      future: _teacherSubjects(teacher.id),
      builder: (context, snapshot) {
        final subjects = snapshot.data ?? [];
        final branchNames = teacher.branchIds
            .map((id) {
              final b = _branches.firstWhere((b) => b.id == id, orElse: () => BranchModel(id: '', branchName: id, branchCode: '', isActive: false, displayOrder: 0));
              return b.branchName;
            })
            .toList();

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primaryBlue.withOpacity(0.12),
                    child: const Icon(
                      Icons.person,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teacher.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'ID: ${teacher.id}',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showTeacherDialog(teacher: teacher);
                      } else if (value == 'delete') {
                        _deleteTeacher(teacher);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildInfoChip(Icons.email_outlined, teacher.email),
                  _buildInfoChip(Icons.phone_outlined, teacher.phone),
                  _buildInfoChip(
                    Icons.apartment_outlined,
                    branchNames.isEmpty ? 'No branches' : branchNames.join(', '),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Assigned Subjects',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Loading subjects...',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              else if (subjects.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'No subjects assigned',
                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: subjects.map((subject) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentOrange.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        subject,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.black54),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13.2,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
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
    _nameController.dispose();
    _teacherIdController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _teachersRef.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, teacherSnapshot) {
        if (teacherSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (teacherSnapshot.hasError) {
          return Center(
            child: Text('Error: ${teacherSnapshot.error}'),
          );
        }

        final teachers =
            teacherSnapshot.data?.docs
                .map((doc) => TeacherModel.fromFirestore(doc))
                .toList() ??
            [];

        return FutureBuilder<int>(
          future: _getAssignedSubjectsCount(),
          builder: (context, subjectCountSnapshot) {
            final subjectCount = subjectCountSnapshot.data ?? 0;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Manage Teachers',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showTeacherDialog(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Teacher'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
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
                          'Teachers Management',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Add, update and manage faculty members from one place.',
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
                        title: 'Total Teachers',
                        value: teachers.length.toString(),
                        icon: Icons.groups_rounded,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 12),
                      _buildTopStat(
                        title: 'Assigned Subjects',
                        value: subjectCount.toString(),
                        icon: Icons.menu_book_rounded,
                        color: AppColors.accentOrange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Faculty List',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (teachers.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(
                        child: Text(
                          'No teachers available',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    )
                  else
                    ...teachers.map(_buildTeacherCard),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
