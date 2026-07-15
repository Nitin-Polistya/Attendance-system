class SubjectModel {
  final String id;
  final String subjectCode;
  final String subjectName;
  final String branchId;
  final String semester;
  final String teacherId;
  final String teacherName;

  SubjectModel({
    required this.id,
    required this.subjectCode,
    required this.subjectName,
    required this.branchId,
    required this.semester,
    required this.teacherId,
    required this.teacherName,
  });

  SubjectModel copyWith({
    String? id,
    String? subjectCode,
    String? subjectName,
    String? branchId,
    String? semester,
    String? teacherId,
    String? teacherName,
  }) {
    return SubjectModel(
      id: id ?? this.id,
      subjectCode: subjectCode ?? this.subjectCode,
      subjectName: subjectName ?? this.subjectName,
      branchId: branchId ?? this.branchId,
      semester: semester ?? this.semester,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'branchId': branchId,
      'semester': semester,
      'teacherId': teacherId,
      'teacherName': teacherName,
    };
  }

  factory SubjectModel.fromMap(Map<String, dynamic> map) {
    return SubjectModel(
      id: map['id'] ?? '',
      subjectCode: map['subjectCode'] ?? '',
      subjectName: map['subjectName'] ?? '',
      branchId: map['branchId'] ?? '',
      semester: map['semester'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
    );
  }
}
