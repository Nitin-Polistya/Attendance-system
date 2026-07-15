import 'package:cloud_firestore/cloud_firestore.dart';

class TeacherModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final List<String> branchIds;
  final List<String> subjects;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  TeacherModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.branchIds,
    required this.subjects,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  factory TeacherModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return TeacherModel(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      branchIds: List<String>.from(data['branchIds'] ?? []),
      subjects: List<String>.from(data['subjects'] ?? []),
      isActive: data['isActive'] ?? true,
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'branchIds': branchIds,
      'subjects': subjects,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  TeacherModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    List<String>? branchIds,
    List<String>? subjects,
    bool? isActive,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return TeacherModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      branchIds: branchIds ?? this.branchIds,
      subjects: subjects ?? this.subjects,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
