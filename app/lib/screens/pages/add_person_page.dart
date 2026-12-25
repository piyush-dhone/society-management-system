import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

/// Admin only: add a resident directly, or create a staff account.
class AddPersonPage extends StatefulWidget {
  final bool isStaff;
  const AddPersonPage({super.key, required this.isStaff});

  @override
  State<AddPersonPage> createState() => _AddPersonPageState();
}

class _AddPersonPageState extends State<AddPersonPage> {
  final name = TextEditingController();
  final flat = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  String? error;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    flat.dispose();
    phone.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        pass.text.length < 4 ||
        (!widget.isStaff && flat.text.trim().isEmpty)) {
      setState(() => error =
          'Fill all required fields (password: at least 4 characters)');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (widget.isStaff) {
        await Api.addStaff(
          name: name.text.trim(),
          email: email.text.trim(),
          password: pass.text,
          phone: phone.text.trim(),
        );
      } else {
        await Api.addResident(
          name: name.text.trim(),
          email: email.text.trim(),
          password: pass.text,
          flat: flat.text.trim(),
          phone: phone.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isStaff ? 'Add staff member' : 'Add resident'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                formField(name, 'Full name'),
                if (!widget.isStaff) formField(flat, 'Flat number'),
                formField(phone, 'Phone (optional)', type: TextInputType.phone),
                formField(email, 'Email (used to log in)',
                    type: TextInputType.emailAddress),
                formField(pass, 'Password', obscure: true),
                if (error != null) ErrorBanner(error!),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : submit,
                    child: Text(loading ? 'Please wait...' : 'Create account'),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.isStaff
                      ? 'Staff can approve or reject join requests, but cannot add or remove members.'
                      : 'The resident is approved straight away and can log in with these details.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
