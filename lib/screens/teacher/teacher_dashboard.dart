import 'package:flutter/material.dart';
import 'package:demo_app/auth/auth_scope.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/screens/teacher/teacher_attendence_history_screen.dart';
import 'package:demo_app/screens/teacher/teacher_attendence_screen.dart';
import 'package:demo_app/screens/teacher/teacher_announcement_screen.dart';
import 'package:demo_app/screens/teacher/teacher_students_screen.dart';
import 'package:demo_app/screens/teacher/teacher_subjects_screen.dart';
import 'package:demo_app/screens/teacher/teacher_timetable_screen.dart';
import 'package:demo_app/services/announcement_firestore_service.dart';
// import 'package:demo_app/services/attendance_firestore_service.dart';
import 'package:demo_app/services/subject_firestore_service.dart';
import 'package:demo_app/services/timetable_firestore_service.dart';

class TeacherDashboard extends StatelessWidget {
  final String teacherId;
  final String teacherName;

  const TeacherDashboard({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthScope.of(context).signOut();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final timetableService = TimetableFirestoreService();
    final subjectService = SubjectFirestoreService();
    // final attendanceService = AttendanceFirestoreService();
    final announcementService = AnnouncementFirestoreService();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Teacher Dashboard',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<dynamic>>(
          stream: timetableService.getTeacherTimetable(teacherId),
          builder: (context, timetableSnapshot) {
            final timetableCount = timetableSnapshot.data?.length ?? 0;

            return StreamBuilder<List<dynamic>>(
              stream: subjectService.getSubjectsByTeacher(teacherId),
              builder: (context, subjectSnapshot) {
                final subjectCount = subjectSnapshot.data?.length ?? 0;

                return FutureBuilder<int>(
                  // Temporarily set to 0 as history query is being refactored
                  future: Future.value(0),
                  builder: (context, attendanceSnapshot) {
                    final attendanceCount = attendanceSnapshot.data ?? 0;

                    return StreamBuilder(
                      stream: announcementService.getAnnouncements(),
                      builder: (context, announcementSnapshot) {
                        final announcementCount =
                            announcementSnapshot.data?.docs.length ?? 0;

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
                                  _buildSectionTitle('Overview'),
                                  const SizedBox(height: 12),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final isSmall =
                                          constraints.maxWidth < 800;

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
                                            title: 'Timetable Slots',
                                            value: timetableCount.toString(),
                                            icon: Icons.schedule_rounded,
                                            accent: AppColors.primaryBlue,
                                          ),
                                          _buildStatCard(
                                            title: 'Subjects',
                                            value: subjectCount.toString(),
                                            icon: Icons.menu_book_rounded,
                                            accent: AppColors.accentOrange,
                                          ),
                                          _buildStatCard(
                                            title: 'Attendance Records',
                                            value: attendanceCount.toString(),
                                            icon: Icons.fact_check_rounded,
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
                                  _buildSectionTitle('Quick Access'),
                                  const SizedBox(height: 12),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final isSmall =
                                          constraints.maxWidth < 900;

                                      return GridView.count(
                                        crossAxisCount: isSmall ? 2 : 3,
                                        crossAxisSpacing: 14,
                                        mainAxisSpacing: 14,
                                        childAspectRatio: isSmall ? 1.18 : 1.45,
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        children: [
                                          _buildQuickActionCard(
                                            title: 'My Timetable',
                                            subtitle:
                                                'View timetable and open attendance directly from periods',
                                            icon: Icons.calendar_month_rounded,
                                            accent: AppColors.primaryBlue,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TeacherTimetableScreen(
                                                        teacherId: teacherId,
                                                        teacherName:
                                                            teacherName,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                          _buildQuickActionCard(
                                            title: 'Mark Attendance',
                                            subtitle:
                                                'Take attendance for your assigned timetable slots',
                                            icon: Icons.how_to_reg_rounded,
                                            accent: AppColors.accentOrange,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TeacherAttendenceScreen(
                                                        teacherId: teacherId,
                                                        teacherName:
                                                            teacherName,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                          _buildQuickActionCard(
                                            title: 'Attendance History',
                                            subtitle:
                                                'See previously saved attendance records',
                                            icon: Icons.history_rounded,
                                            accent: Colors.green,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TeacherAttendenceHistoryScreen(
                                                        teacherId: teacherId,
                                                        teacherName:
                                                            teacherName,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                          _buildQuickActionCard(
                                            title: 'Students',
                                            subtitle:
                                                'See attendance summaries and student details',
                                            icon: Icons.groups_rounded,
                                            accent: Colors.teal,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TeacherStudentsScreen(
                                                        teacherId: teacherId,
                                                        teacherName:
                                                            teacherName,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                          _buildQuickActionCard(
                                            title: 'Subjects',
                                            subtitle:
                                                'View all subjects assigned to you',
                                            icon: Icons.book_rounded,
                                            accent: Colors.indigo,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TeacherSubjectsScreen(
                                                        teacherId: teacherId,
                                                        teacherName:
                                                            teacherName,
                                                      ),
                                                ),
                                              );
                                            },
                                          ),
                                          _buildQuickActionCard(
                                            title: 'Announcements',
                                            subtitle:
                                                'Read and post announcements',
                                            icon: Icons.announcement_rounded,
                                            accent: Colors.deepPurple,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TeacherAnnouncementScreen(
                                                        teacherId: teacherId,
                                                        teacherName:
                                                            teacherName,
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
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome Back',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  teacherName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Teacher ID: $teacherId',
                  style: const TextStyle(color: Colors.white70, fontSize: 13.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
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
        borderRadius: BorderRadius.circular(20),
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
          CircleAvatar(
            radius: 22,
            backgroundColor: accent.withOpacity(0.12),
            child: Icon(icon, color: accent),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, color: Colors.black54),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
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
            CircleAvatar(
              radius: 22,
              backgroundColor: accent.withOpacity(0.12),
              child: Icon(icon, color: accent),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.2, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
