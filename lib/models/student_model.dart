class StudentModel {
  final String id;
  final String name;
  final String rollNo;
  final String branchId;
  final String semester;
  final String email;
  final String phone;

  StudentModel({
    required this.id,
    required this.name,
    required this.rollNo,
    required this.branchId,
    required this.semester,
    required this.email,
    required this.phone,
  });

  StudentModel copyWith({
    String? id,
    String? name,
    String? rollNo,
    String? branchId,
    String? semester,
    String? email,
    String? phone,
  }) {
    return StudentModel(
      id: id ?? this.id,
      name: name ?? this.name,
      rollNo: rollNo ?? this.rollNo,
      branchId: branchId ?? this.branchId,
      semester: semester ?? this.semester,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'rollNo': rollNo,
      'branchId': branchId,
      'semester': semester,
      'email': email,
      'phone': phone,
    };
  }

  factory StudentModel.fromMap(Map<String, dynamic> map) {
    return StudentModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      rollNo: map['rollNo'] ?? '',
      branchId: map['branchId'] ?? '',
      semester: map['semester'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
    );
  }
}
