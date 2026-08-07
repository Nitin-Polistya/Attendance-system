import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:demo_app/screens/admin/manage_branches_screen.dart';
import 'package:demo_app/repositories/branch_failures.dart';

import '../support/fake_branch_repository.dart';

void main() {
  late FakeBranchRepository repository;

  setUp(() {
    repository = FakeBranchRepository();
  });

  tearDown(() async {
    await repository.close();
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ManageBranchesScreen(repository: repository)),
    );
  }

  testWidgets('shows loading, successful, and empty states', (tester) async {
    await pumpScreen(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.emit([FakeBranchRepository.branch()]);
    await tester.pump();
    expect(find.text('Computer Science'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);

    repository.emit(const []);
    await tester.pump();
    expect(
      find.text('No branches found. Add your first branch.'),
      findsOneWidget,
    );
  });

  testWidgets('shows a safe retry state for repository failure', (
    tester,
  ) async {
    await pumpScreen(tester);
    repository.emitError(const BranchPermissionFailure());
    await tester.pump();

    expect(
      find.text(
        'You do not have permission to manage branches with this account.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('Firebase'), findsNothing);
  });

  testWidgets('validates branch form before create submission', (tester) async {
    await pumpScreen(tester);
    repository.emit(const []);
    await tester.pump();

    await tester.tap(find.text('Add Branch'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pump();

    expect(find.text('Branch name is required.'), findsOneWidget);
    expect(find.text('Branch code is required.'), findsOneWidget);
    expect(repository.createCalls, 0);
  });

  testWidgets('submits create and displays duplicate-code failure', (
    tester,
  ) async {
    await pumpScreen(tester);
    repository.emit(const []);
    await tester.pump();

    await tester.tap(find.text('Add Branch'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Computer Science');
    await tester.enterText(fields.at(1), 'CSE');
    await tester.enterText(fields.at(2), '1');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();
    expect(repository.createCalls, 1);
    expect(find.text('Branch added successfully.'), findsOneWidget);

    repository.createFailure = const BranchAlreadyExistsFailure();
    await tester.tap(find.text('Add Branch'));
    await tester.pumpAndSettle();
    final duplicateFields = find.byType(TextFormField);
    await tester.enterText(duplicateFields.at(0), 'Another Computer Science');
    await tester.enterText(duplicateFields.at(1), 'CSE');
    await tester.enterText(duplicateFields.at(2), '2');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('A branch with this code already exists.'),
      findsOneWidget,
    );
  });

  testWidgets('requires deactivation confirmation and supports reactivation', (
    tester,
  ) async {
    await pumpScreen(tester);
    repository.emit([FakeBranchRepository.branch()]);
    await tester.pump();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuItem<String>).last);
    await tester.pumpAndSettle();
    expect(find.text('Deactivate Branch'), findsOneWidget);
    expect(repository.activeCalls, 0);

    await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
    await tester.pumpAndSettle();
    expect(repository.activeCalls, 1);
    expect(repository.lastIsActive, isFalse);

    repository.emit([FakeBranchRepository.branch(isActive: false)]);
    await tester.pumpAndSettle();
    expect(find.text('Inactive'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuItem<String>).last);
    await tester.pumpAndSettle();
    expect(repository.activeCalls, 2);
    expect(repository.lastIsActive, isTrue);
  });
}
