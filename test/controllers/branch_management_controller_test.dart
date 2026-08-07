import 'dart:async';

import 'package:demo_app/controllers/branch_management_controller.dart';
import 'package:demo_app/repositories/branch_failures.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_branch_repository.dart';

void main() {
  late FakeBranchRepository repository;
  late BranchManagementController controller;
  var controllerDisposedByTest = false;

  setUp(() {
    repository = FakeBranchRepository();
    controller = BranchManagementController(repository);
    controllerDisposedByTest = false;
  });

  tearDown(() async {
    if (!controllerDisposedByTest) controller.dispose();
    await repository.close();
  });

  test('starts loading and exposes successful branch updates', () async {
    expect(controller.status, BranchManagementStatus.loading);

    repository.emit([
      FakeBranchRepository.branch(),
      FakeBranchRepository.branch(
        id: 'AIML',
        code: 'AIML',
        name: 'Artificial Intelligence',
        displayOrder: 2,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.status, BranchManagementStatus.loaded);
    expect(controller.branches, hasLength(2));
  });

  test('maps stream failures to typed safe failures', () async {
    repository.emitError(const BranchPermissionFailure());
    await Future<void>.delayed(Duration.zero);

    expect(controller.status, BranchManagementStatus.failure);
    expect(controller.loadFailure, isA<BranchPermissionFailure>());
    expect(controller.loadFailure!.message, isNot(contains('Firebase')));
  });

  test('validates code, name, and display order before submission', () {
    expect(controller.validateCode(''), isNotNull);
    expect(controller.validateCode('C S'), isNotNull);
    expect(controller.validateCode('CSE'), isNull);
    expect(controller.validateName(' '), isNotNull);
    expect(controller.validateName('Computer Science'), isNull);
    expect(controller.validateDisplayOrder('-1'), isNotNull);
    expect(controller.validateDisplayOrder('1'), isNull);
  });

  test('prevents double create submissions while one is pending', () async {
    final completer = Completer<void>();
    repository.createCompleter = completer;

    final first = controller.createBranch(
      code: 'CSE',
      name: 'Computer Science',
      displayOrder: 1,
    );
    final second = await controller.createBranch(
      code: 'AIML',
      name: 'Artificial Intelligence',
      displayOrder: 2,
    );

    expect(second, isNull);
    expect(repository.createCalls, 1);
    expect(controller.isSubmitting, isTrue);

    completer.complete();
    expect(await first, isNull);
    expect(controller.isSubmitting, isFalse);
  });

  test('maps duplicate, update, and activation operations', () async {
    repository.createFailure = const BranchAlreadyExistsFailure();
    final createFailure = await controller.createBranch(
      code: 'CSE',
      name: 'Computer Science',
      displayOrder: 1,
    );
    expect(createFailure, isA<BranchAlreadyExistsFailure>());

    expect(
      await controller.updateBranch(
        branchId: 'CSE',
        code: 'CSE',
        name: 'Computer Science and Engineering',
        displayOrder: 1,
      ),
      isNull,
    );
    expect(repository.updateCalls, 1);

    expect(
      await controller.setBranchActive(branchId: 'CSE', isActive: false),
      isNull,
    );
    expect(repository.activeCalls, 1);
    expect(repository.lastIsActive, isFalse);
  });

  test('disposes the repository subscription', () async {
    controller.dispose();
    controllerDisposedByTest = true;
    repository.emit([FakeBranchRepository.branch()]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.branches, isEmpty);
  });
}
