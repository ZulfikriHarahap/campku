import 'package:flutter/material.dart';

import 'package:campku/shared/auth/auth_layout.dart';
import 'package:campku/shared/auth/login_form.dart';
import 'package:campku/shared/auth/login_screen.dart';
import 'package:campku/shared/services/auth_service.dart';

class AdminLoginScreen extends StatelessWidget {
  const AdminLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      showBack: Navigator.canPop(context),
      title: 'Masuk Admin',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LoginForm(role: UserRole.admin),
          const Divider(height: 28),
          Center(
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              ),
              icon: const Icon(Icons.hiking),
              label: const Text('Masuk sebagai Pengguna'),
            ),
          ),
        ],
      ),
    );
  }
}
