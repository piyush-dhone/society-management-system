import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';
import '../home/home_shell.dart';
import 'join_society_screen.dart';
import 'register_society_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  String? error;
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> doLogin() async {
    if (email.text.trim().isEmpty || pass.text.isEmpty) {
      setState(() => error = 'Enter your email and password');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await Api.login(email.text.trim(), pass.text);
      if (!mounted) return;
      final user = SessionUser(
        name: data['name'] as String,
        role: data['role'] as String,
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeShell(user: user)),
      );
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: const BoxDecoration(
                      color: AppColors.lilac,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.apartment,
                        size: 48, color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Society Manager',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sign in to continue',
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  formField(email, 'Email', type: TextInputType.emailAddress),
                  formField(pass, 'Password', obscure: true),
                  if (error != null) ErrorBanner(error!),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: loading ? null : doLogin,
                      child: Text(loading ? 'Please wait...' : 'Login'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RegisterSocietyScreen()),
                    ),
                    child: const Text('Create a new society (admin)'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const JoinSocietyScreen()),
                    ),
                    child: const Text('Join with a society code (resident)'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
