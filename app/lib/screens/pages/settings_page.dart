import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

/// Society details. Everyone can see the name; only the admin can rename it.
class SettingsPage extends StatefulWidget {
  final SessionUser user;
  const SettingsPage({super.key, required this.user});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Map<String, dynamic>? info;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final s = await Api.societyInfo();
      if (!mounted) return;
      societyName.value = '${s['name'] ?? ''}';
      setState(() => info = s);
    } catch (e) {
      if (e is ApiException && (e.status == 401 || e.status == 422)) {
        if (!mounted) return;
        await goToLogin(context);
        return;
      }
      if (mounted) setState(() => error = errorText(e));
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _rename() async {
    final current = '${info?['name'] ?? ''}';
    final ctrl = TextEditingController(text: current);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename society'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Society name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || newName == current) return;
    try {
      final saved = await Api.renameSociety(newName);
      societyName.value = saved; // side menu and home update immediately
      if (!mounted) return;
      setState(() => info = {...?info, 'name': saved});
      _toast('Society renamed');
    } catch (e) {
      if (mounted) _toast(errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = '${info?['name'] ?? ''}';
    final code = '${info?['code'] ?? ''}';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        if (error != null) ErrorBanner(error!),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleIcon(Icons.apartment,
                      iconColor: AppColors.pink),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Society name',
                          style: TextStyle(color: AppColors.hint),
                        ),
                        Text(
                          name.isEmpty ? '...' : name,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.user.isAdmin)
                    IconButton(
                      icon: const Icon(Icons.edit, color: AppColors.primary),
                      tooltip: 'Rename society',
                      onPressed: info == null ? null : _rename,
                    ),
                ],
              ),
              if (code.isNotEmpty) ...[
                const Divider(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Society code: $code',
                        style: const TextStyle(color: AppColors.ink),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, color: AppColors.primary),
                      tooltip: 'Copy code',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        _toast('Code copied');
                      },
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (!widget.user.isAdmin)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Only the admin can change the society name.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
      ],
    );
  }
}
