import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/services/announcement_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/widgets/panel_layout.dart';

class TeacherAnnouncementScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherAnnouncementScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<TeacherAnnouncementScreen> createState() =>
      _TeacherAnnouncementScreenState();
}

class _TeacherAnnouncementScreenState extends State<TeacherAnnouncementScreen> {
  final AnnouncementFirestoreService _announcementService =
      AnnouncementFirestoreService();

  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _titleController =
      TextEditingController(text: 'Announcement');

  final List<String> _allBranches = const [
    'CSE',
    'ECE',
    'ME',
    'CE',
    'EE',
  ];

  final List<int> _allSemesters = const [1, 2, 3, 4, 5, 6, 7, 8];

  String _audienceType = 'students';
  bool _allBranchesSelected = true;
  bool _allSemestersSelected = true;

  final Set<String> _selectedBranches = {};
  final Set<int> _selectedSemesters = {};

  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  List<String> _targetRolesFromAudience(String audienceType) {
    switch (audienceType) {
      case 'teachers':
        return ['Teacher'];
      case 'both':
        return ['Teacher', 'Student'];
      case 'custom':
        return ['Student'];
      case 'students':
      default:
        return ['Student'];
    }
  }

  List<String> _buildTargetClassKeys({
    required List<String> branches,
    required List<int> semesters,
    required bool allBranches,
    required bool allSemesters,
  }) {
    if (allBranches || allSemesters) return [];

    final List<String> keys = [];
    for (final branch in branches) {
      for (final semester in semesters) {
        keys.add('${branch}_$semester');
      }
    }
    return keys;
  }

  Future<void> _postAnnouncement() async {
    final message = _messageController.text.trim();
    final title = _titleController.text.trim().isEmpty
        ? 'Announcement'
        : _titleController.text.trim();

    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter announcement message')),
      );
      return;
    }

    if (!_allBranchesSelected && _selectedBranches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one branch')),
      );
      return;
    }

    if (!_allSemestersSelected && _selectedSemesters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one semester')),
      );
      return;
    }

    final targetBranches =
        _allBranchesSelected ? <String>[] : _selectedBranches.toList()..sort();

    final targetSemesters =
        _allSemestersSelected ? <int>[] : _selectedSemesters.toList()..sort();

    final targetClassKeys = _buildTargetClassKeys(
      branches: targetBranches,
      semesters: targetSemesters,
      allBranches: _allBranchesSelected,
      allSemesters: _allSemestersSelected,
    );

    setState(() => _sending = true);

    try {
      await _announcementService.addAnnouncement(
        senderId: widget.teacherId,
        senderName: widget.teacherName,
        senderRole: 'teacher',
        title: title,
        message: message,
        audienceType: _audienceType,
        allBranches: _allBranchesSelected,
        allSemesters: _allSemestersSelected,
        targetBranches: targetBranches,
        targetSemesters: targetSemesters,
        targetClassKeys: targetClassKeys,
        isActive: true,
      );

      _titleController.text = 'Announcement';
      _messageController.clear();
      _audienceType = 'students';
      _allBranchesSelected = true;
      _allSemestersSelected = true;
      _selectedBranches.clear();
      _selectedSemesters.clear();

      if (!mounted) return;
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement posted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to post announcement: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Future<void> _deleteAnnouncement(String docId) async {
    try {
      await _announcementService.deleteAnnouncement(docId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  String _formatAudienceLabel(String audienceType) {
    switch (audienceType) {
      case 'teachers':
        return 'Teachers Only';
      case 'both':
        return 'Teachers & Students';
      case 'custom':
        return 'Custom';
      case 'students':
      default:
        return 'Students Only';
    }
  }

  String _buildScopeText(Map<String, dynamic> data) {
    final bool allBranches = data['allBranches'] == true;
    final bool allSemesters = data['allSemesters'] == true;
    final List<String> branches =
        List<String>.from(data['targetBranches'] ?? const []);
    final List<dynamic> semestersRaw = data['targetSemesters'] ?? const [];

    final semesters = semestersRaw.map((e) => e.toString()).toList();

    final branchText =
        allBranches ? 'All Branches' : (branches.isEmpty ? '-' : branches.join(', '));
    final semesterText =
        allSemesters ? 'All Semesters' : (semesters.isEmpty ? '-' : semesters.join(', '));

    return '$branchText • $semesterText';
  }

  @override
  Widget build(BuildContext context) {
    return PanelLayout(
      title: 'Announcements',
      userType: PanelUserType.teacher,
      teacherId: widget.teacherId,
      teacherName: widget.teacherName,
      accentColor: AppColors.primaryBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildComposer(),
          const SizedBox(height: 18),
          const Text(
            'Recent Announcements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _announcementService.getAnnouncements(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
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

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Text(
                      'No announcements found',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                );
              }

              return ListView.builder(
                itemCount: docs.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();

                  final title = (data['title'] ?? 'Announcement').toString();
                  final message = (data['message'] ?? '').toString();
                  final senderName =
                      (data['senderName'] ?? 'Unknown').toString();
                  final senderRole =
                      (data['senderRole'] ?? 'unknown').toString();
                  final audienceType =
                      (data['audienceType'] ?? 'students').toString();

                  final isOwnAnnouncement =
                      (data['senderId'] ?? '').toString() == widget.teacherId;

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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  AppColors.primaryBlue.withOpacity(0.12),
                              child: const Icon(
                                Icons.campaign_rounded,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$senderName • ${senderRole.toUpperCase()}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isOwnAnnouncement)
                              IconButton(
                                onPressed: () => _deleteAnnouncement(doc.id),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.red,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          message,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildInfoChip(
                              Icons.groups_rounded,
                              _formatAudienceLabel(audienceType),
                            ),
                            _buildInfoChip(
                              Icons.account_tree_rounded,
                              _buildScopeText(data),
                            ),
                            if (data['isActive'] == true)
                              _buildInfoChip(
                                Icons.check_circle_outline_rounded,
                                'Active',
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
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
            'Post New Announcement',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: 'Title',
              prefixIcon: const Icon(Icons.title_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _messageController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Message',
              hintText: 'Write announcement here...',
              alignLabelWithHint: true,
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 64),
                child: Icon(Icons.edit_note_rounded),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isSmall = constraints.maxWidth < 720;

              if (isSmall) {
                return Column(
                  children: [
                    _buildAudienceCard(),
                    const SizedBox(height: 14),
                    _buildTargetCard(),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildAudienceCard()),
                  const SizedBox(width: 14),
                  Expanded(child: _buildTargetCard()),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _sending ? null : _postAnnouncement,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_sending ? 'Posting...' : 'Post Announcement'),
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

  Widget _buildAudienceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Audience',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _audienceType,
            decoration: InputDecoration(
              labelText: 'Send To',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'students',
                child: Text('Students Only'),
              ),
              DropdownMenuItem(
                value: 'teachers',
                child: Text('Teachers Only'),
              ),
              DropdownMenuItem(
                value: 'both',
                child: Text('Teachers & Students'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _audienceType = value;
              });
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primaryBlue,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Selected roles: ${_targetRolesFromAudience(_audienceType).join(', ')}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Target Classes',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            value: _allBranchesSelected,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'All Branches',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Send to every branch'),
            activeThumbColor: AppColors.primaryBlue,
            onChanged: (value) {
              setState(() {
                _allBranchesSelected = value;
                if (value) _selectedBranches.clear();
              });
            },
          ),
          if (!_allBranchesSelected) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allBranches.map((branch) {
                final selected = _selectedBranches.contains(branch);
                return _buildSelectableChip(
                  label: branch,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _selectedBranches.remove(branch);
                      } else {
                        _selectedBranches.add(branch);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          SwitchListTile(
            value: _allSemestersSelected,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'All Semesters',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Send to every semester'),
            activeThumbColor: AppColors.primaryBlue,
            onChanged: (value) {
              setState(() {
                _allSemestersSelected = value;
                if (value) _selectedSemesters.clear();
              });
            },
          ),
          if (!_allSemestersSelected) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allSemesters.map((semester) {
                final selected = _selectedSemesters.contains(semester);
                return _buildSelectableChip(
                  label: 'Sem $semester',
                  selected: selected,
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _selectedSemesters.remove(semester);
                      } else {
                        _selectedSemesters.add(semester);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectableChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryBlue.withOpacity(0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? AppColors.primaryBlue : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primaryBlue : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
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
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}