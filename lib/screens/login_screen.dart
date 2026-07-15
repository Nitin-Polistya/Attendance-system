import 'package:demo_app/screens/student/student_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/screens/admin/admin_dashboard.dart';
import 'package:demo_app/screens/teacher/teacher_dashboard.dart';
import 'package:demo_app/services/student_firestore_service.dart';
import 'package:demo_app/services/teacher_firestore_service.dart';

class LoginScreen extends StatefulWidget {
  final String selectedRole;

  const LoginScreen({
    super.key,
    required this.selectedRole,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Future<void> _login() async {
    final enteredId = _idController.text.trim();

    if (enteredId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your ID')),
      );
      return;
    }

    if (widget.selectedRole == 'Admin') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const AdminDashboard(),
        ),
      );
      return;
    }

    try {
      if (widget.selectedRole == 'Teacher') {
        final teacherService = TeacherFirestoreService();
        final teacher = await teacherService.loginTeacher(enteredId);

        if (!mounted) return;

        if (teacher == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Teacher not found')),
          );
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherDashboard(
              teacherId: teacher.id,
              teacherName: teacher.name,
            ),
          ),
        );
        return;
      }

      if (widget.selectedRole == 'Student') {
        final studentService = StudentFirestoreService();
        final student = await studentService.loginStudent(enteredId);

        if (!mounted) return;

        if (student == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Student not found')),
          );
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StudentDashboard(
              student: student,
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Login failed with error: $e');
      debugPrint('Stacktrace: $stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login Error: ${e.toString()}')),
      );
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String get _idLabel {
    switch (widget.selectedRole) {
      case 'Teacher':
        return 'Teacher ID';
      case 'Student':
        return 'Roll Number';
      default:
        return 'Admin ID';
    }
  }

  Color get _roleColor {
    switch (widget.selectedRole) {
      case 'Teacher':
        return Colors.green;
      case 'Student':
        return Colors.deepOrange;
      default:
        return Colors.blue;
    }
  }

  IconData get _roleIcon {
    switch (widget.selectedRole) {
      case 'Teacher':
        return Icons.badge_rounded;
      case 'Student':
        return Icons.school_rounded;
      default:
        return Icons.admin_panel_settings_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFF6F7FB),
        foregroundColor: Colors.black,
        title: const Text('Login'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(15),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: _roleColor.withAlpha(30),
                      child: Icon(
                        _roleIcon,
                        size: 34,
                        color: _roleColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${widget.selectedRole} Login',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Enter your credentials to continue',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _idController,
                      decoration: InputDecoration(
                        labelText: _idLabel,
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _roleColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}