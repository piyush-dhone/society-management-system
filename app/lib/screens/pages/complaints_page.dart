import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

/// Residents file complaints. The server decides who can see each one.
class ComplaintsPage extends StatefulWidget {
  final SessionUser user;
  const ComplaintsPage({super.key, required this.user});

  @override
  State<ComplaintsPage> createState() => _ComplaintsPageState();
}

class _ComplaintsPageState extends State<ComplaintsPage> {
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
      final list = await Api.complaints();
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

  Future<void> openForm() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ComplaintForm()),
    );
    if (saved == true) await load();
  }

  Future<void> setStatus(int id, String status) async {
    try {
      await Api.setComplaintStatus(id, status);
      await load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  Widget tile(Map<String, dynamic> c) {
    final d = DateTime.parse('${c['created_at']}').toLocal();
    final private = c['is_private'] == true;
    return ListTile(
      leading: Icon(private ? Icons.lock_outline : Icons.public,
          color: AppColors.pink),
      title: Text(
        '${c['title']}',
        style:
            const TextStyle(color: AppColors.ink, fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${c['body']}\nStatus: ${c['status']}\n${private ? 'Private' : 'Public'}, ${c['author']}, '
        'flat ${c['flat_number'] ?? '-'}, ${d.day}/${d.month}/${d.year}',
        style: const TextStyle(color: AppColors.hint),
      ),
      trailing: widget.user.isManager
          ? PopupMenuButton<String>(
              tooltip: 'Change status',
              onSelected: (s) => setStatus(c['id'] as int, s),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'open', child: Text('Open')),
                PopupMenuItem(value: 'in progress', child: Text('In progress')),
                PopupMenuItem(value: 'resolved', child: Text('Resolved')),
              ],
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.user.role == 'resident'
          ? FloatingActionButton.extended(
              onPressed: openForm,
              icon: const Icon(Icons.add),
              label: const Text('Complain'),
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
                          child: Text('No complaints yet',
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

class ComplaintForm extends StatefulWidget {
  const ComplaintForm({super.key});

  @override
  State<ComplaintForm> createState() => _ComplaintFormState();
}

class _ComplaintFormState extends State<ComplaintForm> {
  final title = TextEditingController();
  final body = TextEditingController();
  bool private = true; // safer default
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
      await Api.addComplaint(title.text, body.text, private);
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
      appBar: AppBar(title: const Text('New complaint')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ErrorBanner(error!),
          formField(title, 'Title'),
          TextField(
            controller: body,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            style: const TextStyle(color: AppColors.ink),
            decoration: const InputDecoration(
              hintText: 'Details',
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              value: private,
              onChanged: (v) => setState(() => private = v),
              title: Text(private ? 'Private' : 'Public'),
              subtitle: Text(private
                  ? 'Only you, staff and admin can see it'
                  : 'Everyone in the society can see it'),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Submitting...' : 'Submit complaint'),
          ),
        ],
      ),
    );
  }
}
