import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/services/announcement_firestore_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:demo_app/utils/college_config.dart';
import 'package:demo_app/widgets/panel_layout.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();

  final AnnouncementFirestoreService _service = AnnouncementFirestoreService();

  bool _isPosting = false;

  String _selectedAudienceType = 'BOTH';
  bool _allBranches = true;
  bool _allSemesters = true;

  List<String> _selectedBranches = [];
  List<int> _selectedSemesters = [];

  final branchMap = CollegeConfig.branchMap;
  final semesters = CollegeConfig.semesters;

  Future<void> _postAnnouncement() async {
    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter title and message')),
      );
      return;
    }

    if (!_allBranches && _selectedBranches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one branch')),
      );
      return;
    }

    if (!_allSemesters && _selectedSemesters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one semester')),
      );
      return;
    }

    final List<String> classKeys = [];
    if (!_allBranches && !_allSemesters) {
      for (final branch in _selectedBranches) {
        for (final semester in _selectedSemesters) {
          classKeys.add('${branch}_$semester');
        }
      }
    }

    setState(() => _isPosting = true);

    try {
      await _service.addAnnouncement(
        senderId: 'A001',
        senderName: 'Admin',
        senderRole: 'admin',
        title: title,
        message: message,
        audienceType: _selectedAudienceType,
        allBranches: _allBranches,
        allSemesters: _allSemesters,
        targetBranches: _allBranches ? [] : _selectedBranches,
        targetSemesters: _allSemesters ? [] : _selectedSemesters,
        targetClassKeys: classKeys,
        isActive: true,
      );

      _titleController.clear();
      _messageController.clear();

      setState(() {
        _selectedAudienceType = 'BOTH';
        _allBranches = true;
        _allSemesters = true;
        _selectedBranches = [];
        _selectedSemesters = [];
      });

      if (!mounted) return;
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
        setState(() => _isPosting = false);
      }
    }
  }

  Future<void> _deleteAnnouncement(String docId, String title) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('Delete Announcement'),
        content: Text('Are you sure you want to delete "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _service.deleteAnnouncement(docId);

                if (!mounted) return;
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Announcement deleted successfully'),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Delete failed: $e')),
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
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';
    return DateFormat('dd MMM yyyy, hh:mm a').format(timestamp.toDate());
  }

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'teacher':
        return Colors.green;
      case 'admin':
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  IconData _roleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'teacher':
        return Icons.badge_rounded;
      case 'admin':
        return Icons.admin_panel_settings_rounded;
      default:
        return Icons.campaign_rounded;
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

  Widget _buildAnnouncementCard(String docId, Map<String, dynamic> data) {
    final senderRole = (data['senderRole'] ?? '').toString();
    final senderName = (data['senderName'] ?? '').toString();
    final title = (data['title'] ?? '').toString();
    final message = (data['message'] ?? '').toString();
    final audienceType = (data['audienceType'] ?? 'BOTH').toString();
    final allBranches = data['allBranches'] == true;
    final allSemesters = data['allSemesters'] == true;
    final createdAt = data['createdAt'] as Timestamp?;

    final branches =
        List<String>.from(data['targetBranches'] ?? const <String>[]);
    final targetSemesters =
        List<dynamic>.from(data['targetSemesters'] ?? const <dynamic>[]);

    final color = _roleColor(senderRole);
    final icon = _roleIcon(senderRole);

    final branchLabels = branches
        .map((code) => branchMap[code] ?? code)
        .join(', ');

    String targetText;
    if (allBranches && allSemesters) {
      targetText = 'Audience: $audienceType | All branches | All semesters';
    } else {
      targetText =
          'Audience: $audienceType | '
          'Branches: ${branchLabels.isEmpty ? '-' : branchLabels} | '
          'Semesters: ${targetSemesters.isEmpty ? '-' : targetSemesters.join(', ')}';
    }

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
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'By $senderName (${senderRole.isEmpty ? 'unknown' : senderRole})',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') {
                    _deleteAnnouncement(docId, title);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            message,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            targetText,
            style: const TextStyle(
              fontSize: 12.8,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  senderRole.isEmpty ? 'unknown' : senderRole,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatTimestamp(createdAt),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionCard({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PanelLayout(
      title: 'Announcements',
      userType: PanelUserType.admin,
      accentColor: Colors.blue,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _service.getAnnouncements(),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? [];

          final adminCount = docs.where((doc) {
            final data = doc.data();
            return (data['senderRole'] ?? '').toString().toLowerCase() == 'admin';
          }).length;

          final teacherCount = docs.where((doc) {
            final data = doc.data();
            return (data['senderRole'] ?? '').toString().toLowerCase() == 'teacher';
          }).length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0D3B66), Color(0xFF0D3B66)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shared Announcements',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Post important notices and target teachers, students, or both.',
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
                    title: 'Total Announcements',
                    value: docs.length.toString(),
                    icon: Icons.campaign_rounded,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 12),
                  _buildTopStat(
                    title: 'Admin Posts',
                    value: adminCount.toString(),
                    icon: Icons.admin_panel_settings_rounded,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 12),
                  _buildTopStat(
                    title: 'Teacher Posts',
                    value: teacherCount.toString(),
                    icon: Icons.badge_rounded,
                    color: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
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
                    const Text(
                      'Post New Announcement',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        prefixIcon: const Icon(Icons.title_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _messageController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Message',
                        alignLabelWithHint: true,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 72),
                          child: Icon(Icons.message_outlined),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedAudienceType,
                      decoration: InputDecoration(
                        labelText: 'Audience',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'STUDENTS',
                          child: Text('Students'),
                        ),
                        DropdownMenuItem(
                          value: 'TEACHERS',
                          child: Text('Teachers'),
                        ),
                        DropdownMenuItem(
                          value: 'BOTH',
                          child: Text('Teachers & Students'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedAudienceType = value ?? 'BOTH';
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    _buildSelectionCard(
                      title: 'Branch Scope',
                      child: Column(
                        children: [
                          SwitchListTile(
                            value: _allBranches,
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Send to all branches'),
                            onChanged: (value) {
                              setState(() {
                                _allBranches = value;
                                if (value) _selectedBranches.clear();
                              });
                            },
                          ),
                          if (!_allBranches)
                            ...branchMap.entries.map((entry) {
                              final code = entry.key;
                              final label = entry.value;
                              return CheckboxListTile(
                                value: _selectedBranches.contains(code),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: Text(label),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _selectedBranches.add(code);
                                    } else {
                                      _selectedBranches.remove(code);
                                    }
                                  });
                                },
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildSelectionCard(
                      title: 'Semester Scope',
                      child: Column(
                        children: [
                          SwitchListTile(
                            value: _allSemesters,
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Send to all semesters'),
                            onChanged: (value) {
                              setState(() {
                                _allSemesters = value;
                                if (value) _selectedSemesters.clear();
                              });
                            },
                          ),
                          if (!_allSemesters)
                            ...semesters.map((sem) {
                              final semesterNumber = int.tryParse(sem) ?? 0;
                              return CheckboxListTile(
                                value:
                                    _selectedSemesters.contains(semesterNumber),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: Text('Semester $sem'),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _selectedSemesters.add(semesterNumber);
                                    } else {
                                      _selectedSemesters.remove(semesterNumber);
                                    }
                                  });
                                },
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isPosting ? null : _postAnnouncement,
                        icon: _isPosting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded),
                        label: Text(
                          _isPosting ? 'Posting...' : 'Post Announcement',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'All Announcements',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (snapshot.connectionState == ConnectionState.waiting)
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
              else if (docs.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Text(
                      'No announcements available',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                )
              else
                ...docs.map((doc) {
                  return _buildAnnouncementCard(doc.id, doc.data());
                }),
            ],
          );
        },
      ),
    );
  }
}