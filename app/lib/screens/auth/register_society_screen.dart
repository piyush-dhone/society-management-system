import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                formField(society, 'Society / apartment name'),
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'You can rename it later from Settings.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
                formField(name, 'Your name (admin)'),
                formField(email, 'Email', type: TextInputType.emailAddress),
                formField(pass, 'Password', obscure: true),
                if (error != null) ErrorBanner(error!),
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
        ),
      ),
    );
  }
}
