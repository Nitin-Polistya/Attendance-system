import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/repositories/branch_failures.dart';
import 'package:demo_app/repositories/branch_repository.dart';

enum BranchManagementStatus { loading, loaded, failure }

class BranchManagementController extends ChangeNotifier {
  BranchManagementController(this._repository) {
    _startWatching();
  }

  final BranchRepository _repository;
  StreamSubscription<List<BranchModel>>? _subscription;
  List<BranchModel> _branches = const [];
  BranchManagementStatus _status = BranchManagementStatus.loading;
  BranchFailure? _loadFailure;
  BranchFailure? _operationFailure;
  bool _isSubmitting = false;
  bool _disposed = false;

  List<BranchModel> get branches => List.unmodifiable(_branches);
  BranchManagementStatus get status => _status;
  BranchFailure? get loadFailure => _loadFailure;
  BranchFailure? get operationFailure => _operationFailure;
  bool get isSubmitting => _isSubmitting;

  String? validateCode(String? value) {
    if (value == null) return 'Branch code is required.';
    return BranchValidation.codeMessage(value);
  }

  String? validateName(String? value) {
    if (value == null) return 'Branch name is required.';
    return BranchValidation.nameMessage(value);
  }

  String? validateDisplayOrder(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Display order is required.';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) return 'Display order must be a whole number.';
    if (parsed < 0) return 'Display order must be zero or greater.';
    return null;
  }

  Future<void> retry() async {
    await _subscription?.cancel();
    if (_disposed) return;
    _startWatching();
  }

  Future<BranchFailure?> createBranch({
    required String code,
    required String name,
    required int displayOrder,
  }) {
    return _runOperation(() async {
      await _repository.createBranch(
        code: code,
        name: name,
        displayOrder: displayOrder,
      );
    });
  }

  Future<BranchFailure?> updateBranch({
    required String branchId,
    required String code,
    required String name,
    required int displayOrder,
  }) {
    return _runOperation(() async {
      await _repository.updateBranch(
        branchId: branchId,
        code: code,
        name: name,
        displayOrder: displayOrder,
      );
    });
  }

  Future<BranchFailure?> setBranchActive({
    required String branchId,
    required bool isActive,
  }) {
    return _runOperation(() async {
      await _repository.setBranchActive(branchId: branchId, isActive: isActive);
    });
  }

  void clearOperationFailure() {
    if (_operationFailure == null) return;
    _operationFailure = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _startWatching() {
    _loadFailure = null;
    _status = BranchManagementStatus.loading;
    notifyListeners();

    _subscription = _repository
        .watchBranches(includeInactive: true)
        .listen(
          (branches) {
            if (_disposed) return;
            _branches = branches;
            _status = BranchManagementStatus.loaded;
            _loadFailure = null;
            notifyListeners();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (_disposed) return;
            _status = BranchManagementStatus.failure;
            _loadFailure = BranchFailureMapper.fromError(error);
            notifyListeners();
          },
        );
  }

  Future<BranchFailure?> _runOperation(
    Future<void> Function() operation,
  ) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _operationFailure = null;
    notifyListeners();

    try {
      await operation();
      return null;
    } catch (error) {
      final failure = BranchFailureMapper.fromError(error);
      _operationFailure = failure;
      return failure;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
