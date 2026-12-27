import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

/// Everyone reads; admin and staff can also post, edit and delete.
class AnnouncementsPage extends StatefulWidget {
  final SessionUser user;
  const AnnouncementsPage({super.key, required this.user});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final list = await Api.announcements();
      if (!mounted) return;
      setState(() {
        items = list;
        error = null;
      });
    } catch (e) {
      if (e is ApiException && (e.status == 401 || e.status == 422)) {
        if (mounted) await goToLogin(context);
        return;
      }
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openForm([Map<String, dynamic>? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AnnouncementForm(item: item)),
    );
    if (saved == true) await load();
  }

  Future<void> delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: Text('"${item['title']}" will be removed for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.deleteAnnouncement(item['id'] as int);
      await load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  String date(String iso) {
    final d = DateTime.parse(iso).toLocal();
    return '${d.day}/${d.month}/${d.year}';
  }

  Widget tile(Map<String, dynamic> a) => ListTile(
        title: Text(
          '${a['title']}',
          style: const TextStyle(
              color: AppColors.ink, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${a['body']}\n${a['author']}, ${date('${a['created_at']}')}',
          style: const TextStyle(color: AppColors.hint),
        ),
        trailing: widget.user.isManager
            ? PopupMenuButton<String>(
                onSelected: (v) => v == 'edit' ? openForm(a) : delete(a),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              )
            : null,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.user.isManager
          ? FloatingActionButton.extended(
              onPressed: openForm,
              icon: const Icon(Icons.add),
              label: const Text('Post'),
            )
          : null,
      body: PagePanel(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 88),
                  children: [
                    if (error != null) ErrorBanner(error!),
                    if (error == null && items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(
                          child: Text('No announcements yet',
                              style: TextStyle(color: AppColors.hint)),
                        ),
                      ),
                    ...items.map(tile),
                  ],
                ),
              ),
      ),
    );
  }
}

/// New announcement, or edit when [item] is given.
class AnnouncementForm extends StatefulWidget {
  final Map<String, dynamic>? item;
  const AnnouncementForm({super.key, this.item});

  @override
  State<AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<AnnouncementForm> {
  late final title =
      TextEditingController(text: '${widget.item?['title'] ?? ''}');
  late final body =
      TextEditingController(text: '${widget.item?['body'] ?? ''}');
  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await Api.saveAnnouncement(
          widget.item?['id'] as int?, title.text, body.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = errorText(e);
          saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.item == null ? 'New announcement' : 'Edit announcement'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ErrorBanner(error!),
          formField(title, 'Title'),
          // grows to several lines, unlike the shared one-line formField
          TextField(
            controller: body,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            style: const TextStyle(color: AppColors.ink),
            decoration: const InputDecoration(
              hintText: 'Message',
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
    );
  }
}
