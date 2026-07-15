import 'package:demo_app/models/dashboard_stats_model.dart';
import 'package:demo_app/screens/admin/announcements_screen.dart';
import 'package:demo_app/screens/admin/manage_branches_screen.dart';
import 'package:demo_app/screens/admin/manage_students_screen.dart';
import 'package:demo_app/screens/admin/manage_subjects_screen.dart';
import 'package:demo_app/screens/admin/manage_teachers_screen.dart';
import 'package:demo_app/screens/admin/manage_timetable_screen.dart';
import 'package:demo_app/screens/role_selection_screen.dart';
import 'package:demo_app/services/admin_dashboard_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:flutter/material.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;

  final AdminDashboardService _dashboardService = AdminDashboardService();

  late Future<DashboardStatsModel> _statsFuture;
  late Future<List<Map<String, dynamic>>> _recentActivityFuture;

  final List<_AdminMenuItem> menuItems = const [
    _AdminMenuItem(
      title: 'Dashboard',
      icon: Icons.dashboard,
    ),
    _AdminMenuItem(
      title: 'Announcements',
      icon: Icons.campaign,
    ),
    _AdminMenuItem(
      title: 'Manage Teachers',
      icon: Icons.person,
    ),
    _AdminMenuItem(
      title: 'Manage Subjects',
      icon: Icons.menu_book,
    ),
    _AdminMenuItem(
      title: 'Manage Students',
      icon: Icons.school,
    ),
    _AdminMenuItem(
      title: 'Manage Timetable',
      icon: Icons.schedule,
    ),
    _AdminMenuItem(
      title: 'Manage Branches',
      icon: Icons.account_tree,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  void _loadDashboardData() {
    _statsFuture = _dashboardService.fetchDashboardStats();
    _recentActivityFuture = _dashboardService.fetchRecentActivity();
  }

  Future<void> _refreshDashboard() async {
    setState(() {
      _loadDashboardData();
    });
  }

  void _onMenuTap(int index, BuildContext context, {required bool isDesktop}) {
    setState(() {
      selectedIndex = index;
    });

    if (!isDesktop) {
      Navigator.pop(context);
    }
  }

  void _logout(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const RoleSelectionScreen(),
      ),
      (route) => false,
    );
  }

  String get _selectedTitle => menuItems[selectedIndex].title;

  Widget _buildContentArea(BuildContext context) {
    switch (selectedIndex) {
      case 0:
        return _buildDashboardHome(context);
      case 1:
        return const AnnouncementsScreen();
      case 2:
        return const ManageTeachersContent();
      case 3:
        return const ManageSubjectsContent();
      case 4:
        return const ManageStudentsContent();
      case 5:
        return const ManageTimetableContent();
      case 6:
        return const ManageBranchesScreen();
      default:
        return _buildDashboardHome(context);
    }
  }

  Widget _buildDashboardHome(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshDashboard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeBanner(),
            const SizedBox(height: 20),

            FutureBuilder<DashboardStatsModel>(
              future: _statsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Text(
                      'Failed to load dashboard stats: ${snapshot.error}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }

                final stats = snapshot.data!;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isSmall = constraints.maxWidth < 900;
                    return GridView.count(
                      crossAxisCount: isSmall ? 2 : 3,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: isSmall ? 1.45 : 1.75,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildStatCard(
                          title: 'Total Teachers',
                          value: stats.totalTeachers.toString(),
                          icon: Icons.groups_rounded,
                          color: AppColors.primaryBlue,
                        ),
                        _buildStatCard(
                          title: 'Total Students',
                          value: stats.totalStudents.toString(),
                          icon: Icons.school_rounded,
                          color: Colors.orange,
                        ),
                        _buildStatCard(
                          title: 'Total Subjects',
                          value: stats.totalSubjects.toString(),
                          icon: Icons.menu_book_rounded,
                          color: Colors.green,
                        ),
                        _buildStatCard(
                          title: 'Timetable Entries',
                          value: stats.totalTimetableEntries.toString(),
                          icon: Icons.schedule_rounded,
                          color: Colors.purple,
                        ),
                        _buildStatCard(
                          title: 'Announcements',
                          value: stats.totalAnnouncements.toString(),
                          icon: Icons.campaign_rounded,
                          color: Colors.red,
                        ),
                        _buildStatCard(
                          title: 'Total Branches',
                          value: stats.totalBranches.toString(),
                          icon: Icons.account_tree,
                          color: Colors.blue,
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 24),

            const Text(
              'Quick Access',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 14),

            LayoutBuilder(
              builder: (context, constraints) {
                final isSmall = constraints.maxWidth < 900;
                return GridView.count(
                  crossAxisCount: isSmall ? 2 : 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: isSmall ? 1.15 : 1.45,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildQuickActionCard(
                      title: 'Announcements',
                      subtitle: 'Post and manage important updates',
                      icon: Icons.campaign,
                      onTap: () => setState(() => selectedIndex = 1),
                    ),
                    _buildQuickActionCard(
                      title: 'Manage Teachers',
                      subtitle: 'Add, edit and organize faculty',
                      icon: Icons.person,
                      onTap: () => setState(() => selectedIndex = 2),
                    ),
                    _buildQuickActionCard(
                      title: 'Manage Subjects',
                      subtitle: 'Assign subjects and teachers',
                      icon: Icons.menu_book,
                      onTap: () => setState(() => selectedIndex = 3),
                    ),
                    _buildQuickActionCard(
                      title: 'Manage Students',
                      subtitle: 'Maintain student records',
                      icon: Icons.school,
                      onTap: () => setState(() => selectedIndex = 4),
                    ),
                    _buildQuickActionCard(
                      title: 'Manage Timetable',
                      subtitle: 'Create class and period mapping',
                      icon: Icons.schedule,
                      onTap: () => setState(() => selectedIndex = 5),
                    ),
                    _buildQuickActionCard(
                      title: 'Manage Branches',
                      subtitle: 'Create, edit and manage branches',
                      icon: Icons.account_tree,
                      onTap: () => setState(() => selectedIndex = 6),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            const Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 14),

            FutureBuilder<List<Map<String, dynamic>>>(
              future: _recentActivityFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final items = snapshot.data ?? [];

                if (items.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Text(
                      'No recent activity available',
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 14,
                      ),
                    ),
                  );
                }

                return Column(
                  children: items.map((item) {
                    final type = (item['type'] ?? '').toString();

                    IconData leadingIcon;
                    Color leadingColor;

                    switch (type) {
                      case 'announcement':
                        leadingIcon = Icons.campaign_rounded;
                        leadingColor = Colors.red;
                        break;
                      case 'teacher':
                        leadingIcon = Icons.person;
                        leadingColor = AppColors.primaryBlue;
                        break;
                      case 'branch':
                        leadingIcon = Icons.account_tree;
                        leadingColor = Colors.blue;
                        break;
                      default:
                        leadingIcon = Icons.info_outline;
                        leadingColor = Colors.grey;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: leadingColor.withValues(alpha: 0.12),
                            child: Icon(leadingIcon, color: leadingColor),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (item['title'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  (item['subtitle'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0D3B66),
            Color(0xFF145DA0),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            height: 70,
            width: 70,
            padding: const EdgeInsets.all(8),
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Manage your institute efficiently from one central admin panel.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14.5,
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
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(
              icon,
              color: color,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 26,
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
                color: Colors.black.withValues(alpha: 0.04),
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
                backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.12),
                child: Icon(
                  icon,
                  color: AppColors.primaryBlue,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Colors.black45,
                  ),
                ],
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

  Widget _adminDrawer(BuildContext context, {required bool isDesktop}) {
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            color: AppColors.primaryBlue,
            child: Column(
              children: [
                Image.asset(
                  'assets/images/siet-logo.png',
                  height: 70,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Admin Panel',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(menuItems.length, (index) {
            final item = menuItems[index];
            return _drawerItem(
              item.icon,
              item.title,
              selected: selectedIndex == index,
              onTap: () => _onMenuTap(index, context, isDesktop: isDesktop),
            );
          }),
          const Spacer(),
          const Divider(height: 1),
          _drawerItem(
            Icons.logout,
            'Logout',
            onTap: () => _logout(context),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _drawerItem(
    IconData icon,
    String title, {
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primaryBlue.withValues(alpha: 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: selected ? AppColors.primaryBlue : Colors.black54,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: selected ? AppColors.primaryBlue : Colors.black87,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 800;

        return Scaffold(
          backgroundColor: const Color(0xFFF6F7FB),
          appBar: AppBar(
            backgroundColor: AppColors.primaryBlue,
            title: Text(
              _selectedTitle,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            leading: isDesktop
                ? null
                : Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(Icons.menu),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
          ),
          drawer: isDesktop ? null : _adminDrawer(context, isDesktop: isDesktop),
          body: Row(
            children: [
              if (isDesktop)
                SizedBox(
                  width: 260,
                  child: _adminDrawer(context, isDesktop: isDesktop),
                ),
              Expanded(
                child: _buildContentArea(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AdminMenuItem {
  final String title;
  final IconData icon;

  const _AdminMenuItem({
    required this.title,
    required this.icon,
  });
}