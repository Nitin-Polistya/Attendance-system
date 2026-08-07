import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/repositories/branch_failures.dart';
import 'package:demo_app/repositories/branch_repository.dart';
import 'package:demo_app/repositories/firestore_branch_repository.dart';

/// Compatibility adapter for screens that still consume branch reads.
///
/// New branch-management code must depend on [BranchRepository]. This adapter
/// remains until the other branch dropdown consumers are migrated. Its old
/// delete API now performs soft deactivation and never hard-deletes a record.
@Deprecated('Use BranchRepository for new branch access.')
class BranchFirestoreService {
  BranchFirestoreService({BranchRepository? repository})
    : _repository = repository ?? FirestoreBranchRepository();

  final BranchRepository _repository;

  Stream<List<BranchModel>> getBranchesStream() =>
      _repository.watchBranches(includeInactive: true);

  Stream<List<BranchModel>> getActiveBranchesStream() =>
      _repository.watchBranches();

  Future<void> addBranch({
    required String branchName,
    required String branchCode,
    required int displayOrder,
    bool isActive = true,
  }) async {
    final branch = await _repository.createBranch(
      code: branchCode,
      name: branchName,
      displayOrder: displayOrder,
    );
    if (!isActive) {
      await _repository.setBranchActive(branchId: branch.id, isActive: false);
    }
  }

  Future<void> updateBranch({
    required String docId,
    required String branchName,
    required String branchCode,
    required int displayOrder,
    required bool isActive,
  }) async {
    final current = await _repository.getById(docId);
    if (current == null) throw const BranchNotFoundFailure();

    await _repository.updateBranch(
      branchId: docId,
      code: branchCode,
      name: branchName,
      displayOrder: displayOrder,
    );
    if (current.isActive != isActive) {
      await _repository.setBranchActive(branchId: docId, isActive: isActive);
    }
  }

  Future<void> toggleBranchStatus({
    required String docId,
    required bool currentStatus,
  }) => _repository.setBranchActive(branchId: docId, isActive: !currentStatus);

  /// Deprecated compatibility behavior: delete means soft deactivation.
  Future<void> deleteBranch(String docId) =>
      _repository.setBranchActive(branchId: docId, isActive: false);

  Future<int> getActiveBranchesCount() async =>
      (await _repository.watchBranches().first).length;
}
