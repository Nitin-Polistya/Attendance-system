import 'package:flutter/material.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';

class StudentProfileScreen extends StatefulWidget {
  final StudentModel student;

  const StudentProfileScreen({
    super.key,
    required this.student,
  });

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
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

  @override
  Widget build(BuildContext context) {
    final branchName = _getBranchName(widget.student.branchId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopCard(branchName),
              const SizedBox(height: 18),
              _buildSectionTitle('Personal Information'),
              const SizedBox(height: 12),
              _buildInfoCard(
                children: [
                  _buildInfoTile(
                    icon: Icons.badge_rounded,
                    label: 'Student ID',
                    value: widget.student.id,
                  ),
                  _buildDivider(),
                  _buildInfoTile(
                    icon: Icons.person_rounded,
                    label: 'Full Name',
                    value: widget.student.name,
                  ),
                  _buildDivider(),
                  _buildInfoTile(
                    icon: Icons.numbers_rounded,
                    label: 'Roll Number',
                    value: widget.student.rollNo,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildSectionTitle('Academic Information'),
              const SizedBox(height: 12),
              _buildInfoCard(
                children: [
                  _buildInfoTile(
                    icon: Icons.account_tree_rounded,
                    label: 'Branch',
                    value: branchName,
                  ),
                  _buildDivider(),
                  _buildInfoTile(
                    icon: Icons.school_rounded,
                    label: 'Semester',
                    value: widget.student.semester.toString(),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _buildSectionTitle('Contact Information'),
              const SizedBox(height: 12),
              _buildInfoCard(
                children: [
                  _buildInfoTile(
                    icon: Icons.email_rounded,
                    label: 'Email',
                    value: widget.student.email.isEmpty ? 'Not available' : widget.student.email,
                  ),
                  _buildDivider(),
                  _buildInfoTile(
                    icon: Icons.phone_rounded,
                    label: 'Phone',
                    value: widget.student.phone.isEmpty ? 'Not available' : widget.student.phone,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopCard(String branchName) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: Colors.white.withOpacity(0.16),
            child: const Icon(
              Icons.person_rounded,
              size: 40,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.student.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$branchName • Semester ${widget.student.semester}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Roll No: ${widget.student.rollNo}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildInfoCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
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
      child: Column(children: children),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.accentOrange.withOpacity(0.12),
            child: Icon(
              icon,
              color: AppColors.accentOrange,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      color: Colors.grey.shade200,
    );
  }
}
