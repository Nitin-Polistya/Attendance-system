class TimetableModel {
  final String id;
  final String branchId;
  final String semester;
  final String day;
  final int period;
  final String subjectId;
  final String subjectCode;
  final String subjectName;
  final String teacherId;
  final String teacherName;
  final String lectureType;
  final String room;

  TimetableModel({
    required this.id,
    required this.branchId,
    required this.semester,
    required this.day,
    required this.period,
    required this.subjectId,
    required this.subjectCode,
    required this.subjectName,
    required this.teacherId,
    required this.teacherName,
    required this.lectureType,
    required this.room,
  });

  TimetableModel copyWith({
    String? id,
    String? branchId,
    String? semester,
    String? day,
    int? period,
    String? subjectId,
    String? subjectCode,
    String? subjectName,
    String? teacherId,
    String? teacherName,
    String? lectureType,
    String? room,
  }) {
    return TimetableModel(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      semester: semester ?? this.semester,
      day: day ?? this.day,
      period: period ?? this.period,
      subjectId: subjectId ?? this.subjectId,
      subjectCode: subjectCode ?? this.subjectCode,
      subjectName: subjectName ?? this.subjectName,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      lectureType: lectureType ?? this.lectureType,
      room: room ?? this.room,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'branchId': branchId,
      'semester': semester,
      'day': day,
      'period': period,
      'subjectId': subjectId,
      'subjectCode': subjectCode,
      'subjectName': subjectName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'lectureType': lectureType,
      'room': room,
    };
  }

  factory TimetableModel.fromMap(Map<String, dynamic> map) {
    return TimetableModel(
      id: map['id'] ?? '',
      branchId: map['branchId'] ?? '',
      semester: map['semester'] ?? '',
      day: map['day'] ?? '',
      period: map['period'] ?? 0,
      subjectId: map['subjectId'] ?? '',
      subjectCode: map['subjectCode'] ?? '',
      subjectName: map['subjectName'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      lectureType: map['lectureType'] ?? 'Theory',
      room: map['room'] ?? '',
    );
  }
}
