import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';

class MaintenancePage extends StatefulWidget {
  final SessionUser user;
  const MaintenancePage({super.key, required this.user});

  @override
  State<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends State<MaintenancePage> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  bool get isAdmin => widget.user.role == 'admin';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final list = await Api.bills();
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
      MaterialPageRoute(builder: (_) => const BillForm()),
    );
    if (saved == true) await load();
  }

  Future<void> setPaid(int id, bool paid) async {
    try {
      await Api.setBillPaid(id, paid);
      await load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(e))));
    }
  }

  Widget tile(Map<String, dynamic> b) {
    final paid = b['paid'] == true;
    return RecordCard(
      icon: Icons.receipt_long_outlined,
      title: '${b['title']}: ₹${b['amount']}',
      tag: paid ? 'PAID' : 'UNPAID',
      tagColor: paid ? const Color(0xFF2E7D32) : AppColors.pink,
      details: [
        '${b['resident']}, flat ${b['flat_number'] ?? '-'}',
        'Due ${niceDate(b['due_date'])}',
      ],
      // only the admin can tick a bill off
      trailing: isAdmin
          ? Checkbox(
              value: paid,
              onChanged: (v) => setPaid(b['id'] as int, v ?? false),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending = items
        .where((b) => b['paid'] != true)
        .fold<int>(0, (sum, b) => sum + (b['amount'] as int));
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: openForm,
              icon: const Icon(Icons.add),
              label: const Text('Bill'),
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
                    if (error == null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('Pending: ₹$pending',
                            style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 20,
                                fontWeight: FontWeight.bold)),
                      ),
                    if (error == null && items.isEmpty)
                      const EmptyState(Icons.receipt_long_outlined, 'No bills yet'),
                    ...items.map(tile),
                  ],
                ),
              ),
      ),
    );
  }
}

class BillForm extends StatefulWidget {
  const BillForm({super.key});

  @override
  State<BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<BillForm> {
  final title = TextEditingController();
  final amount = TextEditingController();
  DateTime due = DateUtils.dateOnly(DateTime.now());
  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await Api.addBills(title.text, int.tryParse(amount.text.trim()),
          due.toIso8601String().substring(0, 10));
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
      appBar: AppBar(title: const Text('New bill for all residents')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) ErrorBanner(error!),
          formField(title, 'Title, e.g. Maintenance Jan 2027'),
          formField(amount, 'Amount per resident (₹)',
              type: TextInputType.number),
          const Text('Due date'),
          Container(
            height: 180,
            color: Colors.white,
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              initialDateTime: due,
              minimumYear: 2020,
              maximumYear: 2035,
              onDateTimeChanged: (d) => due = d,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Creating...' : 'Create bills'),
          ),
        ],
      ),
    );
  }
}
