class DashboardStatsModel {
  final int totalTeachers;
  final int totalStudents;
  final int totalSubjects;
  final int totalTimetableEntries;
  final int totalAnnouncements;
  final int totalBranches;

  const DashboardStatsModel({
    required this.totalTeachers,
    required this.totalStudents,
    required this.totalSubjects,
    required this.totalTimetableEntries,
    required this.totalAnnouncements,
    required this.totalBranches,
  });

  factory DashboardStatsModel.fromMap(Map<String, dynamic> map) {
    return DashboardStatsModel(
      totalTeachers: map['totalTeachers'] ?? 0,
      totalStudents: map['totalStudents'] ?? 0,
      totalSubjects: map['totalSubjects'] ?? 0,
      totalTimetableEntries: map['totalTimetableEntries'] ?? 0,
      totalAnnouncements: map['totalAnnouncements'] ?? 0,
      totalBranches: map['totalBranches'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalTeachers': totalTeachers,
      'totalStudents': totalStudents,
      'totalSubjects': totalSubjects,
      'totalTimetableEntries': totalTimetableEntries,
      'totalAnnouncements': totalAnnouncements,
      'totalBranches': totalBranches,
    };
  }
}
