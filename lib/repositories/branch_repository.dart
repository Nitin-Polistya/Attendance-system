import 'package:demo_app/models/branch_model.dart';

import 'branch_failures.dart';

abstract interface class BranchRepository {
  /// Streams branches in deterministic normalized-code/name/ID order.
  ///
  /// Inactive records are excluded by default. Malformed records and backend
  /// failures are emitted as typed [BranchFailure] errors.
  Stream<List<BranchModel>> watchBranches({bool includeInactive = false});

  /// Returns the canonical or compatibility branch with [branchId], or null
  /// when the document does not exist.
  Future<BranchModel?> getById(String branchId);

  /// Returns a branch with the normalized code, or null when none exists.
  Future<BranchModel?> getByNormalizedCode(String normalizedCode);

  /// Creates an active canonical branch. The normalized code is the new
  /// document ID, so equivalent concurrent creates cannot overwrite it.
  Future<BranchModel> createBranch({
    required String code,
    required String name,
    required int displayOrder,
  });

  /// Updates name/display order for an existing branch. Branch codes are
  /// immutable because changing them would require a reference-safe move.
  Future<BranchModel> updateBranch({
    required String branchId,
    required String code,
    required String name,
    required int displayOrder,
  });

  /// Soft-deactivates or reactivates a branch. Hard delete is intentionally
  /// not part of the repository contract.
  Future<void> setBranchActive({
    required String branchId,
    required bool isActive,
  });
}
