import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

class DashboardPage extends StatefulWidget {
  final SessionUser user;
  const DashboardPage({super.key, required this.user});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  String code = ''; // only admin and staff receive the society code
  String? error;
  late final Future<List<Map<String, dynamic>>> latest = Api.announcements();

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
      setState(() => code = '${s['code'] ?? ''}');
    } catch (e) {
      if (e is ApiException && (e.status == 401 || e.status == 422)) {
        if (!mounted) return;
        await goToLogin(context);
        return;
      }
      if (mounted) setState(() => error = errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Hello, ${widget.user.name}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.user.roleLabel,
          style: const TextStyle(color: Colors.white70, fontSize: 15),
        ),
        const SizedBox(height: 20),
        if (error != null) ErrorBanner(error!),
        AppCard(
          child: Row(
            children: [
              const CircleIcon(Icons.apartment, size: 48, iconColor: AppColors.pink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: societyName,
                      builder: (context, name, _) => Text(
                        name.isEmpty ? 'Your society' : name,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (code.isNotEmpty)
                      Text(
                        'Society code: $code',
                        style: const TextStyle(color: AppColors.hint),
                      ),
                  ],
                ),
              ),
              if (code.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.copy, color: AppColors.primary),
                  tooltip: 'Copy code',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Code copied')),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: latest,
            builder: (context, snap) {
              final list = snap.data ?? [];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Latest announcements',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (snap.connectionState != ConnectionState.done)
                    const LinearProgressIndicator()
                  else if (snap.hasError)
                    const Text('Could not load announcements',
                        style: TextStyle(color: AppColors.hint))
                  else if (list.isEmpty)
                    const Text('Nothing posted yet',
                        style: TextStyle(color: AppColors.hint)),
                  for (final a in list.take(3))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${a['title']}'),
                      subtitle: Text('${a['body']}',
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
