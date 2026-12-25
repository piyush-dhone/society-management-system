import 'package:flutter/material.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_shell.dart';
import 'services/api.dart';

void main() => runApp(const SocietyApp());

class SocietyApp extends StatelessWidget {
  const SocietyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Society Manager',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const Splash(),
      );
}

/// Decides where to go on startup: logged in -> home, otherwise -> login.
class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final token = await Api.token();
    final name = await Api.savedName();
    final role = await Api.savedRole();
    if (!mounted) return;
    final Widget next = (token != null && name != null && role != null)
        ? HomeShell(user: SessionUser(name: name, role: role))
        : const LoginScreen();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
}
