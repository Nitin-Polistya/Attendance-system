import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:demo_app/models/student_model.dart';
import 'package:demo_app/services/announcement_firestore_service.dart';
import 'package:demo_app/theme/app_colors.dart';

class StudentAnnouncementsScreen extends StatelessWidget {
  final StudentModel student;

  const StudentAnnouncementsScreen({
    super.key,
    required this.student,
  });

  bool _matchesStudent(Map<String, dynamic> data) {
    if (data['isActive'] == false) return false;

    final audienceType =
        (data['audienceType'] ?? '').toString().toLowerCase();

    final allBranches = data['allBranches'] == true;
    final allSemesters = data['allSemesters'] == true;

    final targetBranches =
        List<String>.from(data['targetBranches'] ?? []);
    final targetSemestersRaw =
        List<dynamic>.from(data['targetSemesters'] ?? []);
    final targetSemesters =
        targetSemestersRaw.map((e) => e.toString()).toList();

    final matchesAudience =
        audienceType == 'students' ||
        audienceType == 'both' ||
        audienceType == 'custom';

    final matchesBranch =
        allBranches || targetBranches.contains(student.branchId);

    final matchesSemester =
        allSemesters ||
        targetSemesters.contains(student.semester.toString());

    return matchesAudience && matchesBranch && matchesSemester;
  }

  @override
  Widget build(BuildContext context) {
    final announcementService = AnnouncementFirestoreService();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'Announcements',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: announcementService.getAnnouncements(),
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

            final docs = snapshot.data?.docs ?? [];

            final filteredDocs = docs.where((doc) {
              return _matchesStudent(doc.data());
            }).toList();

            // sort by latest
            filteredDocs.sort((a, b) {
              final aTime = a.data()['createdAt'];
              final bTime = b.data()['createdAt'];

              if (aTime is Timestamp && bTime is Timestamp) {
                return bTime.compareTo(aTime);
              }
              return 0;
            });

            if (filteredDocs.isEmpty) {
              return const Center(
                child: Text(
                  'No announcements available',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: filteredDocs.length,
              itemBuilder: (context, index) {
                final doc = filteredDocs[index];
                final data = doc.data();

                final title = (data['title'] ?? 'Announcement').toString();
                final message = (data['message'] ?? '').toString();
                final senderName = (data['senderName'] ?? '').toString();
                final senderRole = (data['senderRole'] ?? '').toString();
                final createdAt = data['createdAt'];

                String dateText = '';
                if (createdAt is Timestamp) {
                  final date = createdAt.toDate();
                  dateText =
                      '${date.day}/${date.month}/${date.year}';
                }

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
                      // header
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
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
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$senderName • $senderRole',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (dateText.isNotEmpty)
                            Text(
                              dateText,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.black45,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // message
                      Text(
                        message,
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}