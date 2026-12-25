import 'package:flutter/material.dart';
import '../screens/auth/login_screen.dart';
import '../services/api.dart';

/// Who is logged in right now (passed to every page that needs it).
class SessionUser {
  final String name;
  final String role; // admin | staff | resident
  const SessionUser({required this.name, required this.role});

  bool get isAdmin => role == 'admin';
  bool get isManager => role == 'admin' || role == 'staff';
  String get roleLabel =>
      role == 'admin' ? 'Admin' : (role == 'staff' ? 'Staff' : 'Resident');
}

/// Clears the saved login and returns to the login screen.
Future<void> goToLogin(BuildContext context) async {
  await Api.logout();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}
