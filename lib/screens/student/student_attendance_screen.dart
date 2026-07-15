import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/theme/app_colors.dart';

class StudentAttendanceScreen extends StatelessWidget {
  final StudentModel student;

  const StudentAttendanceScreen({
    super.key,
    required this.student,
  });

  double _calculateAttendancePercentage(
    String subjectCode,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final subjectDocs = docs.where((doc) {
      final data = doc.data();
      return (data['subjectCode'] ?? '').toString() == subjectCode;
    }).toList();

    if (subjectDocs.isEmpty) return 0;

    final presentCount = subjectDocs.where((doc) {
      final data = doc.data();
      final attendanceList = (data['studentAttendance'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      final entry = attendanceList.firstWhere(
        (e) => e['studentId'] == student.rollNo,
        orElse: () => <String, dynamic>{},
      );
      return entry['isPresent'] == true;
    }).length;

    return (presentCount / subjectDocs.length) * 100;
  }

  int _lecturesNeededFor75(
    String subjectCode,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final subjectDocs = docs.where((doc) {
      final data = doc.data();
      return (data['subjectCode'] ?? '').toString() == subjectCode;
    }).toList();

    if (subjectDocs.isEmpty) return 0;

    final present = subjectDocs.where((doc) {
      final data = doc.data();
      final attendanceList = (data['studentAttendance'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];
      final entry = attendanceList.firstWhere(
        (e) => e['studentId'] == student.rollNo,
        orElse: () => <String, dynamic>{},
      );
      return entry['isPresent'] == true;
    }).length;

    final total = subjectDocs.length;

    int needed = 0;
    while (((present + needed) / (total + needed)) < 0.75) {
      needed++;
    }
    return needed;
  }

  @override
  Widget build(BuildContext context) {
    final attendanceRef = FirebaseFirestore.instance.collection('attendance');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'My Attendance',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: attendanceRef
              .where('branchId', isEqualTo: student.branchId)
              .where(
                'semester',
                isEqualTo: int.tryParse(student.semester.toString()) ?? 0,
              )
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final allDocs = snapshot.data?.docs ?? [];

            // Filter only records that contain this student
            final studentDocs = allDocs.where((doc) {
              final data = doc.data();
              final attendanceList = (data['studentAttendance'] as List<dynamic>?)
                      ?.map((e) => Map<String, dynamic>.from(e as Map))
                      .toList() ??
                  [];
              return attendanceList.any((e) => e['studentId'] == student.rollNo);
            }).toList();

            final subjectMap = <String, String>{};

            for (final doc in studentDocs) {
              final data = doc.data();
              final subjectCode = (data['subjectCode'] ?? '').toString();
              final subjectName = (data['subjectName'] ?? '').toString();

              if (subjectCode.isNotEmpty) {
                subjectMap[subjectCode] = subjectName;
              }
            }

            final subjectCodes = subjectMap.keys.toList()..sort();

            if (subjectCodes.isEmpty) {
              return const Center(
                child: Text(
                  'No attendance records found',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
              );
            }

            final overallPresent = studentDocs.where((doc) {
              final data = doc.data();
              final attendanceList = (data['studentAttendance'] as List<dynamic>?)
                      ?.map((e) => Map<String, dynamic>.from(e as Map))
                      .toList() ??
                  [];
              final entry = attendanceList.firstWhere(
                (e) => e['studentId'] == student.rollNo,
                orElse: () => <String, dynamic>{},
              );
              return entry['isPresent'] == true;
            }).length;

            final overallPercentage =
                studentDocs.isEmpty ? 0 : (overallPresent / studentDocs.length) * 100;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Attendance Summary',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Overall Attendance: ${overallPercentage.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total Lectures: ${studentDocs.length}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Subject-wise Attendance',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...subjectCodes.map((subjectCode) {
                    final subjectName = subjectMap[subjectCode] ?? subjectCode;
                    final percentage =
                        _calculateAttendancePercentage(subjectCode, studentDocs);
                    final needed =
                        _lecturesNeededFor75(subjectCode, studentDocs);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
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
                          Text(
                            subjectName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Code: $subjectCode',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: (percentage / 100).clamp(0, 1),
                              minHeight: 10,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                percentage >= 75 ? Colors.green : Colors.orange,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Attendance: ${percentage.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                percentage >= 75 ? 'Good' : 'Low',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: percentage >= 75
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Lectures needed for 75%: $needed',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
