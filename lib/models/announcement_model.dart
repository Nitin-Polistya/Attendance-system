import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/core/firestore/firestore_parsers.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';

enum AnnouncementSenderRole {
  admin('admin'),
  teacher('teacher');

  const AnnouncementSenderRole(this.value);

  final String value;

  static AnnouncementSenderRole? tryParse(String value) {
    for (final role in values) {
      if (role.value == value.toLowerCase()) return role;
    }
    return null;
  }
}

enum AnnouncementAudience {
  students('students'),
  teachers('teachers'),
  both('both'),
  custom('custom');

  const AnnouncementAudience(this.value);

  final String value;

  static AnnouncementAudience? tryParse(String value) {
    for (final audience in values) {
      if (audience.value == value.toLowerCase()) return audience;
    }
    return null;
  }
}

class AnnouncementModel {
  AnnouncementModel({
    required this.id,
    required this.title,
    String? body,
    String? message,
    String? senderUid,
    String? senderId,
    this.senderName = '',
    required this.senderRole,
    this.audience = AnnouncementAudience.students,
    List<String> branchIds = const [],
    List<int> semesters = const [],
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
    this.expiresAt,
  }) : body = (body ?? message ?? '').trim(),
       senderUid = (senderUid ?? senderId ?? '').trim(),
       branchIds = List.unmodifiable(branchIds),
       semesters = List.unmodifiable(semesters);

  final String id;
  final String senderUid;
  final String senderName;
  final AnnouncementSenderRole senderRole;
  final String title;
  final String body;
  final AnnouncementAudience audience;
  final List<String> branchIds;
  final List<int> semesters;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? expiresAt;

  String get senderId => senderUid;
  String get message => body;
  String get senderRoleValue => senderRole.value;
  String get audienceValue => audience.value;

  factory AnnouncementModel.fromCanonicalMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'announcements',
    );
    return AnnouncementModel(
      id: id,
      senderUid: FirestoreParsers.requiredString(
        data,
        'senderUid',
        collection: 'announcements',
        documentId: id,
      ),
      senderName:
          FirestoreParsers.optionalString(
            data,
            'senderName',
            collection: 'announcements',
            documentId: id,
          ) ??
          '',
      senderRole: FirestoreParsers.requiredEnum(
        data,
        'senderRole',
        collection: 'announcements',
        documentId: id,
        parse: AnnouncementSenderRole.tryParse,
      ),
      title: FirestoreParsers.requiredString(
        data,
        'title',
        collection: 'announcements',
        documentId: id,
      ),
      body: FirestoreParsers.requiredString(
        data,
        'body',
        collection: 'announcements',
        documentId: id,
      ),
      audience: FirestoreParsers.requiredEnum(
        data,
        'audience',
        collection: 'announcements',
        documentId: id,
        parse: AnnouncementAudience.tryParse,
      ),
      branchIds: FirestoreParsers.requiredStringList(
        data,
        'branchIds',
        collection: 'announcements',
        documentId: id,
      ),
      semesters: FirestoreParsers.requiredIntList(
        data,
        'semesters',
        collection: 'announcements',
        documentId: id,
      ),
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'announcements',
        documentId: id,
      ),
      createdAt: FirestoreParsers.requiredTimestamp(
        data,
        'createdAt',
        collection: 'announcements',
        documentId: id,
      ).toDate(),
      updatedAt: FirestoreParsers.requiredTimestamp(
        data,
        'updatedAt',
        collection: 'announcements',
        documentId: id,
      ).toDate(),
      expiresAt: FirestoreParsers.optionalTimestamp(
        data,
        'expiresAt',
        collection: 'announcements',
        documentId: id,
      )?.toDate(),
    );
  }

  factory AnnouncementModel.fromLegacyMap(
    Map<String, Object?> data, {
    required String documentId,
  }) {
    final id = FirestoreParsers.requiredDocumentId(
      documentId,
      collection: 'announcements',
    );
    return AnnouncementModel(
      id: id,
      senderUid: FirestoreParsers.legacyString(
        data,
        'senderUid',
        alias: 'senderId',
        collection: 'announcements',
        documentId: id,
      ),
      senderName:
          FirestoreParsers.optionalString(
            data,
            'senderName',
            collection: 'announcements',
            documentId: id,
          ) ??
          '',
      senderRole: FirestoreParsers.requiredEnum(
        data,
        'senderRole',
        collection: 'announcements',
        documentId: id,
        parse: AnnouncementSenderRole.tryParse,
      ),
      title: FirestoreParsers.requiredString(
        data,
        'title',
        collection: 'announcements',
        documentId: id,
      ),
      body: FirestoreParsers.legacyString(
        data,
        'body',
        alias: 'message',
        collection: 'announcements',
        documentId: id,
      ),
      audience: FirestoreParsers.requiredEnum(
        data,
        'audience',
        alias: 'audienceType',
        collection: 'announcements',
        documentId: id,
        parse: AnnouncementAudience.tryParse,
      ),
      branchIds: FirestoreParsers.legacyStringList(
        data,
        'branchIds',
        alias: 'targetBranches',
        collection: 'announcements',
        documentId: id,
      ),
      semesters: FirestoreParsers.legacyIntList(
        data,
        'semesters',
        alias: 'targetSemesters',
        collection: 'announcements',
        documentId: id,
      ),
      isActive: FirestoreParsers.requiredBool(
        data,
        'isActive',
        collection: 'announcements',
        documentId: id,
      ),
      createdAt: FirestoreParsers.legacyTimestamp(
        data,
        'createdAt',
        collection: 'announcements',
        documentId: id,
      ).toDate(),
      updatedAt: FirestoreParsers.optionalTimestamp(
        data,
        'updatedAt',
        collection: 'announcements',
        documentId: id,
      )?.toDate(),
      expiresAt: FirestoreParsers.optionalTimestamp(
        data,
        'expiresAt',
        collection: 'announcements',
        documentId: id,
      )?.toDate(),
    );
  }

  factory AnnouncementModel.fromMap(
    Map<String, dynamic> map, [
    String? documentId,
  ]) {
    return AnnouncementModel.fromLegacyMap(
      Map<String, Object?>.from(map),
      documentId: documentId ?? map['id']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    final documentId = id.isEmpty ? '<missing>' : id;
    if (senderUid.isEmpty || body.isEmpty || title.isEmpty) {
      throw SchemaException(
        collection: 'announcements',
        documentId: documentId,
        field: senderUid.isEmpty
            ? 'senderUid'
            : (title.isEmpty ? 'title' : 'body'),
        message:
            'canonical announcement serialization requires identity and content',
      );
    }
    if (updatedAt == null) {
      throw SchemaException(
        collection: 'announcements',
        documentId: documentId,
        field: 'updatedAt',
        message: 'canonical announcement serialization requires timestamps',
      );
    }
    return {
      'senderUid': senderUid,
      if (senderName.isNotEmpty) 'senderName': senderName,
      'senderRole': senderRole.value,
      'title': title,
      'body': body,
      'audience': audience.value,
      'branchIds': branchIds,
      'semesters': semesters,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt!),
      if (expiresAt != null) 'expiresAt': Timestamp.fromDate(expiresAt!),
    };
  }

  Map<String, dynamic> toMap() => toFirestore();

  AnnouncementModel copyWith({
    String? id,
    String? senderUid,
    String? senderName,
    AnnouncementSenderRole? senderRole,
    String? title,
    String? body,
    AnnouncementAudience? audience,
    List<String>? branchIds,
    List<int>? semesters,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? expiresAt,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      senderUid: senderUid ?? this.senderUid,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      title: title ?? this.title,
      body: body ?? this.body,
      audience: audience ?? this.audience,
      branchIds: branchIds ?? this.branchIds,
      semesters: semesters ?? this.semesters,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
