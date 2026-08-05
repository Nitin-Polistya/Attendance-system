import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'auth/auth_scope.dart';
import 'auth/auth_repository.dart';
import 'auth/firebase_auth_repository.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    runApp(MyApp(authRepository: FirebaseAuthRepository()));
  } catch (_) {
    runApp(const MyApp(startupFailed: true));
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.authRepository, this.startupFailed = false});

  final AuthRepository? authRepository;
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
              child: AuthGate(authRepository: repository),
            ),
    );
  }
}
