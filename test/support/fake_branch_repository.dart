import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/repositories/branch_failures.dart';
import 'package:demo_app/repositories/branch_repository.dart';

class FakeBranchRepository implements BranchRepository {
  final StreamController<List<BranchModel>> branchController =
      StreamController<List<BranchModel>>.broadcast();

  BranchFailure? createFailure;
  BranchFailure? updateFailure;
  BranchFailure? activeFailure;
  Completer<void>? createCompleter;
  Completer<void>? updateCompleter;
  Completer<void>? activeCompleter;
  int createCalls = 0;
  int updateCalls = 0;
  int activeCalls = 0;
  String? lastBranchId;
  bool? lastIsActive;

  @override
  Stream<List<BranchModel>> watchBranches({bool includeInactive = false}) =>
      branchController.stream;

  @override
  Future<BranchModel?> getById(String branchId) async => null;

  @override
  Future<BranchModel?> getByNormalizedCode(String normalizedCode) async => null;

  @override
  Future<BranchModel> createBranch({
    required String code,
    required String name,
    required int displayOrder,
  }) async {
    createCalls++;
    final completer = createCompleter;
    if (completer != null) await completer.future;
    final failure = createFailure;
    if (failure != null) throw failure;
    return _branch(
      id: code.trim().toUpperCase(),
      code: code,
      name: name,
      displayOrder: displayOrder,
    );
  }

  @override
  Future<BranchModel> updateBranch({
    required String branchId,
    required String code,
    required String name,
    required int displayOrder,
  }) async {
    updateCalls++;
    final completer = updateCompleter;
    if (completer != null) await completer.future;
    final failure = updateFailure;
    if (failure != null) throw failure;
    return _branch(
      id: branchId,
      code: code,
      name: name,
      displayOrder: displayOrder,
    );
  }

  @override
  Future<void> setBranchActive({
    required String branchId,
    required bool isActive,
  }) async {
    activeCalls++;
    lastBranchId = branchId;
    lastIsActive = isActive;
    final completer = activeCompleter;
    if (completer != null) await completer.future;
    final failure = activeFailure;
    if (failure != null) throw failure;
  }

  void emit(List<BranchModel> branches) => branchController.add(branches);

  void emitError(Object error) => branchController.addError(error);

  Future<void> close() => branchController.close();

  static BranchModel branch({
    String id = 'CSE',
    String code = 'CSE',
    String name = 'Computer Science',
    bool isActive = true,
    int displayOrder = 1,
  }) => _branch(
    id: id,
    code: code,
    name: name,
    isActive: isActive,
    displayOrder: displayOrder,
  );

  static BranchModel _branch({
    required String id,
    required String code,
    required String name,
    bool isActive = true,
    int displayOrder = 0,
  }) {
    final timestamp = DateTime.utc(2026, 1, 1);
    return BranchModel(
      id: id,
      branchCode: code,
      branchName: name,
      isActive: isActive,
      displayOrder: displayOrder,
      createdAt: Timestamp.fromDate(timestamp),
      updatedAt: Timestamp.fromDate(timestamp),
    );
  }
}
