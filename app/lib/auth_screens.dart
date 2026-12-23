import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'home_screens.dart';

Widget formField(
  TextEditingController c,
  String label, {
  bool obscure = false,
  TextInputType? type,
}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );

// ======================= LOGIN =======================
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
      final name = data['name'] as String;
      final role = data['role'] as String;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => role == 'resident'
              ? ResidentHome(name: name)
              : AdminHome(name: name, isAdmin: role == 'admin'),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.apartment, size: 72, color: primary),
                const SizedBox(height: 8),
                Text('Society Manager',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 28),
                formField(email, 'Email', type: TextInputType.emailAddress),
                formField(pass, 'Password', obscure: true),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(error!,
                        style: const TextStyle(color: Colors.red)),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : doLogin,
                    child: Text(loading ? 'Please wait...' : 'Login'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RegisterSocietyScreen()),
                  ),
                  child: const Text('Create a new society (admin)'),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const JoinSocietyScreen()),
                  ),
                  child: const Text('Join with a society code (resident)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================= CREATE SOCIETY (ADMIN) =======================
class RegisterSocietyScreen extends StatefulWidget {
  const RegisterSocietyScreen({super.key});

  @override
  State<RegisterSocietyScreen> createState() => _RegisterSocietyScreenState();
}

class _RegisterSocietyScreenState extends State<RegisterSocietyScreen> {
  final society = TextEditingController();
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  String? error;
  bool loading = false;

  @override
  void dispose() {
    society.dispose();
    name.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (society.text.trim().isEmpty ||
        name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        pass.text.length < 4) {
      setState(() => error = 'Fill all fields (password: at least 4 characters)');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final code = await Api.registerSociety(
        societyName: society.text.trim(),
        name: name.text.trim(),
        email: email.text.trim(),
        password: pass.text,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Society created'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Share this code with your residents so they can join:'),
              const SizedBox(height: 12),
              SelectableText(
                code,
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 3),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              child: const Text('Copy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Go to login'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create society')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            formField(society, 'Society / apartment name'),
            formField(name, 'Your name (admin)'),
            formField(email, 'Email', type: TextInputType.emailAddress),
            formField(pass, 'Password', obscure: true),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: loading ? null : submit,
                child: Text(loading ? 'Please wait...' : 'Create society'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================= JOIN SOCIETY (RESIDENT) =======================
class JoinSocietyScreen extends StatefulWidget {
  const JoinSocietyScreen({super.key});

  @override
  State<JoinSocietyScreen> createState() => _JoinSocietyScreenState();
}

class _JoinSocietyScreenState extends State<JoinSocietyScreen> {
  final code = TextEditingController();
  final name = TextEditingController();
  final flat = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  String? error;
  bool loading = false;

  @override
  void dispose() {
    code.dispose();
    name.dispose();
    flat.dispose();
    phone.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (code.text.trim().isEmpty ||
        name.text.trim().isEmpty ||
        flat.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        pass.text.length < 4) {
      setState(() => error = 'Fill all required fields (password: at least 4 characters)');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await Api.registerResident(
        societyCode: code.text.trim(),
        name: name.text.trim(),
        flat: flat.text.trim(),
        phone: phone.text.trim(),
        email: email.text.trim(),
        password: pass.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registered! You can log in once the admin approves you.'),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join a society')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            formField(code, 'Society code (from your admin)'),
            formField(name, 'Your name'),
            formField(flat, 'Flat number'),
            formField(phone, 'Phone (optional)', type: TextInputType.phone),
            formField(email, 'Email', type: TextInputType.emailAddress),
            formField(pass, 'Password', obscure: true),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: loading ? null : submit,
                child: Text(loading ? 'Please wait...' : 'Register'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
