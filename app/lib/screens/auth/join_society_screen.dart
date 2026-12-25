import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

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
      setState(() => error =
          'Fill all required fields (password: at least 4 characters)');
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
          content:
              Text('Registered! You can log in once the admin approves you.'),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                formField(code, 'Society code (from your admin)'),
                formField(name, 'Your name'),
                formField(flat, 'Flat number'),
                formField(phone, 'Phone (optional)', type: TextInputType.phone),
                formField(email, 'Email', type: TextInputType.emailAddress),
                formField(pass, 'Password', obscure: true),
                if (error != null) ErrorBanner(error!),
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
        ),
      ),
    );
  }
}
