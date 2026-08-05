import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/auth/auth_scope.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/screens/student/student_announcements_screen.dart';
import 'package:demo_app/screens/student/student_attendance_screen.dart';
import 'package:demo_app/screens/student/student_profile_screen.dart';
import 'package:demo_app/screens/student/student_timetable_screen.dart';
import 'package:demo_app/services/announcement_firestore_service.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:flutter/material.dart';

class StudentDashboard extends StatefulWidget {
  final StudentModel student;

  const StudentDashboard({super.key, required this.student});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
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

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthScope.of(context).signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please try again.')),
      );
    }
  }

  double _calculateOverallAttendance(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final relevantDocs = docs.where((doc) {
      final data = doc.data();
      final attendanceList =
          (data['studentAttendance'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      return attendanceList.any((e) => e['studentId'] == widget.student.rollNo);
    }).toList();

    if (relevantDocs.isEmpty) return 0;

    final presentCount = relevantDocs.where((doc) {
      final data = doc.data();
      final attendanceList =
          (data['studentAttendance'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      final entry = attendanceList.firstWhere(
        (e) => e['studentId'] == widget.student.rollNo,
        orElse: () => <String, dynamic>{},
      );
      return entry['isPresent'] == true;
    }).length;

    return (presentCount / relevantDocs.length) * 100;
  }

  int _lecturesNeededFor75(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final relevantDocs = docs.where((doc) {
      final data = doc.data();
      final attendanceList =
          (data['studentAttendance'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      return attendanceList.any((e) => e['studentId'] == widget.student.rollNo);
    }).toList();

    if (relevantDocs.isEmpty) return 0;

    final present = relevantDocs.where((doc) {
      final data = doc.data();
      final attendanceList =
          (data['studentAttendance'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      final entry = attendanceList.firstWhere(
        (e) => e['studentId'] == widget.student.rollNo,
        orElse: () => <String, dynamic>{},
      );
      return entry['isPresent'] == true;
    }).length;

    final total = relevantDocs.length;

    int needed = 0;
    while (((present + needed) / (total + needed)) < 0.75) {
      needed++;
    }
    return needed;
  }

  int _countMatchingAnnouncements(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    int count = 0;

    for (final doc in docs) {
      final data = doc.data();

      if (data['isActive'] == false) continue;

      final audienceType = (data['audienceType'] ?? '')
          .toString()
          .toLowerCase();
      final allBranches = data['allBranches'] == true;
      final allSemesters = data['allSemesters'] == true;

      final targetBranches = List<String>.from(
        data['targetBranches'] ?? const [],
      );
      final targetSemestersRaw = List<dynamic>.from(
        data['targetSemesters'] ?? const [],
      );
      final targetSemesters = targetSemestersRaw
          .map((e) => e.toString())
          .toList();

      final matchesAudience =
          audienceType == 'students' ||
          audienceType == 'both' ||
          audienceType == 'custom';

      final matchesBranch =
          allBranches || targetBranches.contains(widget.student.branchId);

      final matchesSemester =
          allSemesters ||
          targetSemesters.contains(widget.student.semester.toString());

      if (matchesAudience && matchesBranch && matchesSemester) {
        count++;
      }
    }

    return count;
  }

  @override
  Widget build(BuildContext context) {
    final timetableService = TimetableFirestoreService();
    final announcementService = AnnouncementFirestoreService();
    final attendanceRef = FirebaseFirestore.instance.collection('attendance');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Student Dashboard',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: attendanceRef
              .where('branchId', isEqualTo: widget.student.branchId)
              .where(
                'semester',
                isEqualTo:
                    int.tryParse(widget.student.semester.toString()) ?? 0,
              )
              .snapshots(),
          builder: (context, attendanceSnapshot) {
            final attendanceDocs = attendanceSnapshot.data?.docs ?? [];
            final overallAttendance = _calculateOverallAttendance(
              attendanceDocs,
            );
            final neededLectures = _lecturesNeededFor75(attendanceDocs);

            return StreamBuilder<List<dynamic>>(
              stream: timetableService.getClassTimetable(
                widget.student.branchId,
                widget.student.semester.toString(),
              ),
              builder: (context, timetableSnapshot) {
                final timetableCount = timetableSnapshot.data?.length ?? 0;

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: announcementService.getAnnouncements(),
                  builder: (context, announcementSnapshot) {
                    final announcementDocs =
                        announcementSnapshot.data?.docs ?? [];
                    final announcementCount = _countMatchingAnnouncements(
                      announcementDocs,
                    );

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTopBanner(),
                              const SizedBox(height: 20),
                              const Text(
                                'Overview',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final isSmall = constraints.maxWidth < 800;
                                  return GridView.count(
                                    crossAxisCount: isSmall ? 2 : 4,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                    childAspectRatio: isSmall ? 1.35 : 1.55,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    children: [
                                      _buildStatCard(
                                        title: 'Overall Attendance',
                                        value:
                                            '${overallAttendance.toStringAsFixed(1)}%',
                                        icon: Icons.fact_check_rounded,
                                        accent: AppColors.primaryBlue,
                                      ),
                                      _buildStatCard(
                                        title: 'Needed for 75%',
                                        value: neededLectures.toString(),
                                        icon: Icons.trending_up_rounded,
                                        accent: AppColors.accentOrange,
                                      ),
                                      _buildStatCard(
                                        title: 'Timetable Slots',
                                        value: timetableCount.toString(),
                                        icon: Icons.schedule_rounded,
                                        accent: Colors.green,
                                      ),
                                      _buildStatCard(
                                        title: 'Announcements',
                                        value: announcementCount.toString(),
                                        icon: Icons.campaign_rounded,
                                        accent: Colors.deepPurple,
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 22),
                              const Text(
                                'Quick Access',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final isSmall = constraints.maxWidth < 900;
                                  return GridView.count(
                                    crossAxisCount: isSmall ? 2 : 4,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                    childAspectRatio: isSmall ? 1.12 : 1.35,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    children: [
                                      _buildQuickActionCard(
                                        title: 'Attendance',
                                        subtitle:
                                            'Subject-wise details and shortage',
                                        icon: Icons.how_to_reg_rounded,
                                        accent: AppColors.primaryBlue,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  StudentAttendanceScreen(
                                                    student: widget.student,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                      _buildQuickActionCard(
                                        title: 'Timetable',
                                        subtitle: 'View class timetable by day',
                                        icon: Icons.calendar_month_rounded,
                                        accent: AppColors.accentOrange,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  StudentTimetableScreen(
                                                    student: widget.student,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                      _buildQuickActionCard(
                                        title: 'Announcements',
                                        subtitle:
                                            'Read latest updates and notices',
                                        icon: Icons.announcement_rounded,
                                        accent: Colors.deepPurple,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  StudentAnnouncementsScreen(
                                                    student: widget.student,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                      _buildQuickActionCard(
                                        title: 'Profile',
                                        subtitle: 'View your details',
                                        icon: Icons.person_rounded,
                                        accent: Colors.teal,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  StudentProfileScreen(
                                                    student: widget.student,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            height: 72,
            width: 72,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(30),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Image.asset(
              'assets/images/siet-logo.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.student.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_getBranchName(widget.student.branchId)} | Semester ${widget.student.semester} | Roll No: ${widget.student.rollNo}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: accent.withAlpha(30),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: accent.withAlpha(30),
                child: Icon(icon, color: accent),
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Colors.black54,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
