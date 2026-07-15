import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/services/attendance_service.dart';
import 'package:demo_app/theme/app_colors.dart';
import 'package:demo_app/widgets/panel_layout.dart';

class TeacherAttendenceHistoryScreen extends StatelessWidget {
  final String teacherId;
  final String teacherName;

  const TeacherAttendenceHistoryScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  Widget build(BuildContext context) {
    // NOTE: History view currently requires context as individual attendance records are now nested under (branch, semester, subject, lecture).
    // The previous implementation used a global flat collection which is no longer used for scalability reasons.
    // For now, this view is a placeholder until a collection group index or specific context selector is implemented.
    return PanelLayout(
      title: 'Attendance History',
      userType: PanelUserType.teacher,
      teacherId: teacherId,
      teacherName: teacherName,
      accentColor: AppColors.primaryBlue,
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Attendance history is currently being refactored for the new structure.'),
        ),
      ),
    );
  }

  static Widget _buildStateCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  static Widget _buildChip(IconData icon, String label) {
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
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showAttendanceDetails(
    BuildContext context, {
    required String subjectName,
    required String date,
    required String period,
    required Map<String, bool> attendanceMap,
  }) {
    final entries = attendanceMap.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subjectName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Date: $date • Period: $period',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: entries.isEmpty
                      ? const Center(
                          child: Text(
                            'No student attendance found',
                            style: TextStyle(color: Colors.black54),
                          ),
                        )
                      : ListView.builder(
                          itemCount: entries.length,
                          itemBuilder: (context, index) {
                            final entry = entries[index];
                            final rollNo = entry.key;
                            final isPresent = entry.value;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: isPresent
                                        ? Colors.green.withOpacity(0.12)
                                        : Colors.red.withOpacity(0.12),
                                    child: Icon(
                                      isPresent
                                          ? Icons.check_rounded
                                          : Icons.close_rounded,
                                      color:
                                          isPresent ? Colors.green : Colors.red,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      rollNo,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    isPresent ? 'Present' : 'Absent',
                                    style: TextStyle(
                                      color:
                                          isPresent ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}