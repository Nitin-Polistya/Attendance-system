import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'auth/auth_scope.dart';
import 'auth/auth_repository.dart';
import 'auth/firebase_auth_repository.dart';
import 'firebase_options.dart';
import 'repositories/branch_repository.dart';
import 'repositories/branch_repository_scope.dart';
import 'repositories/firestore_branch_repository.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    runApp(
      MyApp(
        authRepository: FirebaseAuthRepository(),
        branchRepository: FirestoreBranchRepository(),
      ),
    );
  } catch (_) {
    runApp(const MyApp(startupFailed: true));
  }
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.authRepository,
    this.branchRepository,
    this.startupFailed = false,
  });

  final AuthRepository? authRepository;
  final BranchRepository? branchRepository;
  final bool startupFailed;

  @override
  Widget build(BuildContext context) {
    final repository = authRepository;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'College Attendance App',
      home: startupFailed || repository == null
          ? const StartupErrorScreen()
          : AuthScope(
              authRepository: repository,
              child: BranchRepositoryScope(
                repository: branchRepository ?? FirestoreBranchRepository(),
                child: AuthGate(authRepository: repository),
              ),
            ),
    );
  }
}
