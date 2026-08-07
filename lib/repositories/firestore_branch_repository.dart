import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:demo_app/models/branch_model.dart';

import 'branch_failures.dart';
import 'branch_repository.dart';

class FirestoreBranchRepository implements BranchRepository {
  FirestoreBranchRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _branchesRef =>
      _firestore.collection('branches');

  @override
  Stream<List<BranchModel>> watchBranches({
    bool includeInactive = false,
  }) async* {
    try {
      Query<Map<String, dynamic>> query = _branchesRef;
      if (!includeInactive) {
        query = query.where('isActive', isEqualTo: true);
      }

      await for (final snapshot in query.snapshots()) {
        final branches = snapshot.docs.map(_parseDocument).toList()
          ..sort(_compareBranches);
        yield List.unmodifiable(branches);
      }
    } catch (error) {
      throw BranchFailureMapper.fromError(error);
    }
  }

  @override
  Future<BranchModel?> getById(String branchId) async {
    final id = _requireDocumentId(branchId);
    try {
      final snapshot = await _branchesRef.doc(id).get();
      if (!snapshot.exists) return null;
      return _parseDocument(snapshot);
    } catch (error) {
      throw BranchFailureMapper.fromError(error);
    }
  }

  @override
  Future<BranchModel?> getByNormalizedCode(String normalizedCode) async {
    final code = BranchValidation.normalizeCode(normalizedCode);
    try {
      final snapshot = await _findExistingCode(code);
      return snapshot == null ? null : _parseDocument(snapshot);
    } catch (error) {
      throw BranchFailureMapper.fromError(error);
    }
  }

  @override
  Future<BranchModel> createBranch({
    required String code,
    required String name,
    required int displayOrder,
  }) async {
    final normalizedCode = BranchValidation.normalizeCode(code);
    final normalizedName = BranchValidation.normalizeName(name);
    BranchValidation.validateDisplayOrder(displayOrder);

    try {
      final existing = await _findExistingCode(normalizedCode);
      if (existing != null) throw const BranchAlreadyExistsFailure();

      // New canonical documents use the normalized code as their ID. The
      // transaction makes the ID reservation atomic for concurrent creates.
      final reference = _branchesRef.doc(normalizedCode);
      final data = BranchModel.canonicalData(
        documentId: reference.id,
        code: normalizedCode,
        name: normalizedName,
        isActive: true,
        displayOrder: displayOrder,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      ).cast<String, dynamic>();

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);
        if (snapshot.exists) throw const _ExistingBranchSignal();
        transaction.set(reference, data);
      });

      final created = await getById(reference.id);
      if (created == null) throw const BranchUnavailableFailure();
      return created;
    } catch (error) {
      if (error is _ExistingBranchSignal) {
        throw const BranchAlreadyExistsFailure();
      }
      throw BranchFailureMapper.fromError(error);
    }
  }

  @override
  Future<BranchModel> updateBranch({
    required String branchId,
    required String code,
    required String name,
    required int displayOrder,
  }) async {
    final id = _requireDocumentId(branchId);
    final normalizedCode = BranchValidation.normalizeCode(code);
    final normalizedName = BranchValidation.normalizeName(name);
    BranchValidation.validateDisplayOrder(displayOrder);

    try {
      final reference = _branchesRef.doc(id);
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);
        if (!snapshot.exists) throw const _MissingBranchSignal();

        final current = _parseDocument(snapshot);
        if (current.codeNormalized != normalizedCode) {
          throw const BranchValidationFailure(
            'Branch code cannot be changed after creation. Create a new branch and update references through a controlled migration.',
          );
        }
        final createdAt = current.createdAt;
        final updatedAt = current.updatedAt;
        if (createdAt == null || updatedAt == null) {
          throw BranchDataFailure(
            collection: 'branches',
            documentId: id,
            field: 'createdAt',
          );
        }

        final data = BranchModel.canonicalData(
          documentId: id,
          code: normalizedCode,
          name: normalizedName,
          isActive: current.isActive,
          displayOrder: displayOrder,
          createdAt: createdAt,
          updatedAt: FieldValue.serverTimestamp(),
        );
        transaction.set(reference, data.cast<String, dynamic>());
      });

      final updated = await getById(id);
      if (updated == null) throw const BranchNotFoundFailure();
      return updated;
    } catch (error) {
      if (error is _MissingBranchSignal) {
        throw const BranchNotFoundFailure();
      }
      throw BranchFailureMapper.fromError(error);
    }
  }

  @override
  Future<void> setBranchActive({
    required String branchId,
    required bool isActive,
  }) async {
    final id = _requireDocumentId(branchId);
    try {
      final reference = _branchesRef.doc(id);
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);
        if (!snapshot.exists) throw const _MissingBranchSignal();

        final current = _parseDocument(snapshot);
        if (current.createdAt == null || current.updatedAt == null) {
          throw BranchDataFailure(
            collection: 'branches',
            documentId: id,
            field: 'createdAt',
          );
        }
        transaction.update(reference, {
          'isActive': isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (error) {
      if (error is _MissingBranchSignal) {
        throw const BranchNotFoundFailure();
      }
      throw BranchFailureMapper.fromError(error);
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> _findExistingCode(
    String normalizedCode,
  ) async {
    final canonical = await _branchesRef
        .where('codeNormalized', isEqualTo: normalizedCode)
        .limit(1)
        .get();
    if (canonical.docs.isNotEmpty) return canonical.docs.first;

    // This compatibility query prevents the new canonical create path from
    // duplicating the legacy service's normalized branchCode values. The
    // transaction below remains the atomic boundary for new canonical IDs.
    final legacy = await _branchesRef
        .where('branchCode', isEqualTo: normalizedCode)
        .limit(1)
        .get();
    if (legacy.docs.isNotEmpty) return legacy.docs.first;
    return null;
  }

  BranchModel _parseDocument(DocumentSnapshot<Map<String, dynamic>> document) {
    final raw = document.data();
    if (raw == null) {
      throw BranchDataFailure(
        collection: 'branches',
        documentId: document.id,
        field: 'document',
      );
    }

    final data = Map<String, Object?>.from(raw);
    try {
      // Legacy aliases remain readable until a controlled migration. Any
      // document containing canonical markers is parsed strictly as canonical.
      if (data.containsKey('code') ||
          data.containsKey('codeNormalized') ||
          data.containsKey('name')) {
        return BranchModel.fromCanonicalMap(data, documentId: document.id);
      }
      return BranchModel.fromLegacyMap(data, documentId: document.id);
    } catch (error) {
      throw BranchFailureMapper.fromError(error);
    }
  }

  static int _compareBranches(BranchModel left, BranchModel right) {
    final order = left.displayOrder.compareTo(right.displayOrder);
    if (order != 0) return order;
    final code = left.codeNormalized.compareTo(right.codeNormalized);
    if (code != 0) return code;
    final name = left.name.compareTo(right.name);
    if (name != 0) return name;
    return left.id.compareTo(right.id);
  }

  static String _requireDocumentId(String value) {
    final id = value.trim();
    if (id.isEmpty || id.contains('/')) {
      throw const BranchValidationFailure('A valid branch ID is required.');
    }
    return id;
  }
}

class _ExistingBranchSignal implements Exception {
  const _ExistingBranchSignal();
}

class _MissingBranchSignal implements Exception {
  const _MissingBranchSignal();
}
