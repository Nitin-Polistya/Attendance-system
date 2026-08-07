import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:demo_app/core/firestore/schema_exception.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/repositories/branch_failures.dart';
import 'package:demo_app/services/branch_firestore_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_branch_repository.dart';

void main() {
  final timestamp = Timestamp.fromDate(DateTime.utc(2026, 1, 1));

  test('normalizes equivalent branch codes centrally', () {
    expect(BranchValidation.normalizeCode(' CSE '), 'CSE');
    expect(BranchValidation.normalizeCode('cse'), 'CSE');
    expect(BranchValidation.codeMessage('C S E'), isNotNull);
    expect(BranchValidation.codeMessage('C'), isNotNull);
    expect(BranchValidation.codeMessage('CSE'), isNull);
  });

  test('canonical branch serialization writes only canonical fields', () {
    final data = BranchModel.canonicalData(
      documentId: 'CSE',
      code: 'cse',
      name: ' Computer Science ',
      isActive: true,
      displayOrder: 1,
      createdAt: timestamp,
      updatedAt: timestamp,
    );

    expect(data['code'], 'CSE');
    expect(data['codeNormalized'], 'CSE');
    expect(data['name'], 'Computer Science');
    expect(data['createdAt'], timestamp);
    expect(data.containsKey('branchCode'), isFalse);
    expect(data.containsKey('branchName'), isFalse);
  });

  test('canonical parser rejects missing or mismatched normalized code', () {
    final missing = <String, Object?>{
      'code': 'CSE',
      'name': 'Computer Science',
      'isActive': true,
      'displayOrder': 1,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    };
    expect(
      () => BranchModel.fromCanonicalMap(missing, documentId: 'CSE'),
      throwsA(isA<SchemaException>()),
    );

    expect(
      () => BranchModel.fromCanonicalMap({
        ...missing,
        'codeNormalized': 'CS',
      }, documentId: 'CSE'),
      throwsA(isA<SchemaException>()),
    );
  });

  test('maps backend and schema errors to safe typed failures', () {
    expect(
      BranchFailureMapper.fromError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
      isA<BranchPermissionFailure>(),
    );
    final dataFailure = BranchFailureMapper.fromError(
      const SchemaException(
        collection: 'branches',
        documentId: 'CSE',
        field: 'name',
        message: 'backend detail must not leak',
      ),
    );
    expect(dataFailure, isA<BranchDataFailure>());
    expect(dataFailure.message, isNot(contains('backend detail')));
  });

  test('deprecated adapter maps delete to soft deactivation', () async {
    final repository = FakeBranchRepository();
    final service = BranchFirestoreService(repository: repository);

    await service.deleteBranch('CSE');

    expect(repository.activeCalls, 1);
    expect(repository.lastBranchId, 'CSE');
    expect(repository.lastIsActive, isFalse);
    await repository.close();
  });
}
