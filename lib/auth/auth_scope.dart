import 'package:flutter/widgets.dart';

import 'auth_repository.dart';

class AuthScope extends InheritedWidget {
  const AuthScope({
    super.key,
    required this.authRepository,
    required super.child,
  });

  final AuthRepository authRepository;

  static AuthRepository of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope is missing above this widget.');
    return scope!.authRepository;
  }

  @override
  bool updateShouldNotify(AuthScope oldWidget) =>
      authRepository != oldWidget.authRepository;
}
