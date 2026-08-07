import 'package:flutter/widgets.dart';

import 'branch_repository.dart';

class BranchRepositoryScope extends InheritedWidget {
  const BranchRepositoryScope({
    super.key,
    required this.repository,
    required super.child,
  });

  final BranchRepository repository;

  static BranchRepository of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<BranchRepositoryScope>();
    assert(
      scope != null,
      'BranchRepositoryScope is missing above this widget.',
    );
    return scope!.repository;
  }

  @override
  bool updateShouldNotify(BranchRepositoryScope oldWidget) =>
      repository != oldWidget.repository;
}
