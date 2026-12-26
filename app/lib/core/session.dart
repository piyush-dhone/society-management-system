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

/// The society's name. Loaded once after login and updated when the admin
/// renames the society, so every screen that listens shows the new name at once.
final ValueNotifier<String> societyName = ValueNotifier<String>('');

/// Clears the saved login and returns to the login screen.
Future<void> goToLogin(BuildContext context) async {
  await Api.logout();
  societyName.value = '';
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}
