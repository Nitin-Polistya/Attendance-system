import 'package:flutter/material.dart';

/// Deprecated compatibility screen.
///
/// It is intentionally not part of the authentication path. A role is
/// resolved from the protected users/{uid} profile after Firebase sign-in.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: const Text(
              'Role selection is no longer used for authentication. Sign in with your authorized account so the server-managed profile can determine access.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
