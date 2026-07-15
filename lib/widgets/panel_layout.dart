import 'package:flutter/material.dart';
import 'package:demo_app/screens/admin/admin_dashboard.dart';
import 'package:demo_app/screens/role_selection_screen.dart';
import 'package:demo_app/screens/teacher/teacher_dashboard.dart';

enum PanelUserType {
  admin,
  teacher,
}

class PanelLayout extends StatelessWidget {
  final String title;
  final Widget child;
  final PanelUserType userType;
  final String? teacherId;
  final String? teacherName;
  final List<Widget>? actions;
  final bool showDashboardButton;
  final bool showLogoutButton;
  final Color accentColor;

  const PanelLayout({
    super.key,
    required this.title,
    required this.child,
    required this.userType,
    this.teacherId,
    this.teacherName,
    this.actions,
    this.showDashboardButton = true,
    this.showLogoutButton = true,
    this.accentColor = Colors.blue,
  });

  void _goToDashboard(BuildContext context) {
    if (userType == PanelUserType.admin) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const AdminDashboard(),
        ),
        (route) => false,
      );
      return;
    }

    if (teacherId == null || teacherName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Teacher information missing for dashboard navigation'),
        ),
      );
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherDashboard(
          teacherId: teacherId!,
          teacherName: teacherName!,
        ),
      ),
      (route) => false,
    );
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

  String get _subtitle {
    switch (userType) {
      case PanelUserType.admin:
        return 'Admin Panel';
      case PanelUserType.teacher:
        return 'Teacher Panel';
    }
  }

  IconData get _leadingIcon {
    switch (userType) {
      case PanelUserType.admin:
        return Icons.admin_panel_settings_rounded;
      case PanelUserType.teacher:
        return Icons.badge_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: accentColor.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _leadingIcon,
                color: accentColor,
                size: 22,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (actions != null) ...actions!,
          if (showDashboardButton)
            IconButton(
              tooltip: 'Dashboard',
              onPressed: () => _goToDashboard(context),
              icon: const Icon(Icons.dashboard_rounded),
            ),
          if (showLogoutButton)
            IconButton(
              tooltip: 'Logout',
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}