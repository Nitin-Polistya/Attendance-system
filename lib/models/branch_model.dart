import 'package:cloud_firestore/cloud_firestore.dart';

class BranchModel {
  final String id;
  final String branchName;
  final String branchCode;
  final bool isActive;
  final int displayOrder;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const BranchModel({
    required this.id,
    required this.branchName,
    required this.branchCode,
    required this.isActive,
    required this.displayOrder,
    this.createdAt,
    this.updatedAt,
  });

  factory BranchModel.fromMap(Map<String, dynamic> map, String docId) {
    return BranchModel(
      id: docId,
      branchName: (map['branchName'] ?? '').toString(),
      branchCode: (map['branchCode'] ?? '').toString(),
      isActive: map['isActive'] ?? true,
      displayOrder: map['displayOrder'] ?? 0,
      createdAt: map['createdAt'] as Timestamp?,
      updatedAt: map['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'branchName': branchName.trim(),
      'branchCode': branchCode.trim().toUpperCase(),
      'isActive': isActive,
      'displayOrder': displayOrder,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  BranchModel copyWith({
    String? id,
    String? branchName,
    String? branchCode,
    bool? isActive,
    int? displayOrder,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return BranchModel(
      id: id ?? this.id,
      branchName: branchName ?? this.branchName,
      branchCode: branchCode ?? this.branchCode,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}