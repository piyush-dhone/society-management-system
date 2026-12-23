import 'package:flutter/material.dart';
import 'api.dart';
import 'auth_screens.dart';
import 'home_screens.dart';

void main() => runApp(const SocietyApp());

class SocietyApp extends StatelessWidget {
  const SocietyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Society Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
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
    Widget next = const LoginScreen();
    if (token != null && name != null && role != null) {
      next = role == 'resident'
          ? ResidentHome(name: name)
          : AdminHome(name: name, isAdmin: role == 'admin');
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
