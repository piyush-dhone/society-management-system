import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

/// Residents get a form. Staff and admin get the list.
class VisitorsPage extends StatelessWidget {
  final SessionUser user;
  const VisitorsPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) =>
      user.isManager ? const VisitorList() : const VisitorForm();
}

class VisitorList extends StatefulWidget {
  const VisitorList({super.key});

  @override
  State<VisitorList> createState() => _VisitorListState();
}

class _VisitorListState extends State<VisitorList> {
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
      final list = await Api.visitors();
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

  Widget tile(Map<String, dynamic> v) {
    final vehicle = '${v['vehicle'] ?? ''}';
    return ListTile(
      leading: const Icon(Icons.how_to_reg_outlined, color: AppColors.pink),
      title: Text(
        '${v['name']}, ${v['visit_date']}',
        style:
            const TextStyle(color: AppColors.ink, fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${v['purpose']}\nPhone ${v['phone']}'
        '${vehicle.isEmpty ? '' : ', vehicle $vehicle'}\n'
        'Visiting ${v['host']}, flat ${v['flat_number'] ?? '-'}',
        style: const TextStyle(color: AppColors.hint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PagePanel(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(8),
                  children: [
                    if (error != null) ErrorBanner(error!),
                    if (error == null && items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(
                          child: Text('No visitors yet',
                              style: TextStyle(color: AppColors.hint)),
                        ),
                      ),
                    ...items.map(tile),
                  ],
                ),
              ),
      );
}

class VisitorForm extends StatefulWidget {
  const VisitorForm({super.key});

  @override
  State<VisitorForm> createState() => _VisitorFormState();
}

class _VisitorFormState extends State<VisitorForm> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final purpose = TextEditingController();
  final vehicle = TextEditingController();
  DateTime day = DateTime.now();
  bool saving = false;
  String? error;

  @override
  void dispose() {
    for (final c in [name, phone, purpose, vehicle]) {
      c.dispose();
    }
    super.dispose();
  }

  String get isoDay => day.toIso8601String().substring(0, 10);

  Future<void> pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: day.isBefore(now) ? now : day,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => day = picked);
  }

  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await Api.addVisitor({
        'name': name.text,
        'phone': phone.text,
        'purpose': purpose.text,
        'vehicle': vehicle.text,
        'visit_date': isoDay,
      });
      if (!mounted) return;
      for (final c in [name, phone, purpose, vehicle]) {
        c.clear();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Visitor details sent')),
      );
    } catch (e) {
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ErrorBanner(error!),
          formField(name, 'Visitor name'),
          formField(phone, 'Visitor phone', type: TextInputType.phone),
          formField(purpose, 'Purpose of visit'),
          formField(vehicle, 'Vehicle number (optional)'),
          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.event_outlined),
              title: Text('Visit date: $isoDay'),
              onTap: pickDay,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Sending...' : 'Send details'),
          ),
        ],
      );
}
