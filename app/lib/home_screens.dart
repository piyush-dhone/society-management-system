import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'auth_screens.dart';

Future<void> goToLogin(BuildContext context) async {
  await Api.logout();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}

// ======================= RESIDENT HOME =======================
class ResidentHome extends StatelessWidget {
  final String name;
  const ResidentHome({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, $name'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => goToLogin(context),
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your account is active.\n\nNotices, dues and complaints are coming soon.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

// ======================= ADMIN / STAFF HOME =======================
// isAdmin = true  -> full control (add/remove residents, manage staff)
// isAdmin = false -> staff: can view, approve and reject pending requests only
class AdminHome extends StatefulWidget {
  final String name;
  final bool isAdmin;
  const AdminHome({super.key, required this.name, this.isAdmin = true});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  Map<String, dynamic>? society;
  List<Map<String, dynamic>> pending = [];
  List<Map<String, dynamic>> active = [];
  List<Map<String, dynamic>> staff = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final s = await Api.society();
      final p = await Api.residents(status: 'pending');
      final a = await Api.residents(status: 'active');
      final st = widget.isAdmin ? await Api.staff() : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        society = s;
        pending = p;
        active = a;
        staff = st;
      });
    } catch (e) {
      // expired token, or this account was removed -> back to login
      if (e is ApiException && (e.status == 401 || e.status == 422)) {
        if (!mounted) return;
        await goToLogin(context);
        return;
      }
      if (mounted) setState(() => error = errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> act(Future<void> Function() fn, String okMsg) async {
    try {
      await fn();
      await load();
      if (mounted) toast(okMsg);
    } catch (e) {
      if (mounted) toast(errorText(e));
    }
  }

  Future<void> confirmRemove(
    Map<String, dynamic> r,
    String title,
    Future<void> Function() onConfirm,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text('${r['name']} will be removed permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await act(onConfirm, 'Removed');
    }
  }

  Future<void> openAdd(bool isStaff) async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddPersonScreen(isStaff: isStaff)),
    );
    if (added == true) {
      await load();
      if (mounted) toast(isStaff ? 'Staff member added' : 'Resident added');
    }
  }

  void showAddMenu() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_add),
              title: const Text('Add resident'),
              onTap: () {
                Navigator.pop(ctx);
                openAdd(false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.badge),
              title: const Text('Add staff member'),
              onTap: () {
                Navigator.pop(ctx);
                openAdd(true);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget emptyList(String text) => ListView(
        children: [
          const SizedBox(height: 60),
          Center(child: Text(text)),
        ],
      );

  Widget residentList(List<Map<String, dynamic>> items, bool isPending) {
    return RefreshIndicator(
      onRefresh: load,
      child: items.isEmpty
          ? emptyList(isPending ? 'No pending requests' : 'No approved residents yet')
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: items.length,
              itemBuilder: (ctx, i) {
                final r = items[i];
                final sub = [
                  'Flat ${r['flat_number'] ?? '-'}',
                  if ((r['phone'] ?? '').toString().isNotEmpty) r['phone'],
                  r['email'],
                ].join('  |  ');

                Widget? trailing;
                if (isPending) {
                  // both admin and staff
                  trailing = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check_circle, color: Colors.green),
                        tooltip: 'Approve',
                        onPressed: () =>
                            act(() => Api.approve(r['id'] as int), 'Approved'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        tooltip: 'Reject',
                        onPressed: () => confirmRemove(
                          r,
                          'Reject request?',
                          () => Api.removeResident(r['id'] as int),
                        ),
                      ),
                    ],
                  );
                } else if (widget.isAdmin) {
                  // only the admin can remove an existing member
                  trailing = IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remove',
                    onPressed: () => confirmRemove(
                      r,
                      'Remove resident?',
                      () => Api.removeResident(r['id'] as int),
                    ),
                  );
                }

                return ListTile(
                  leading: CircleAvatar(
                    child: Text(r['name'].toString().substring(0, 1).toUpperCase()),
                  ),
                  title: Text(r['name'].toString()),
                  subtitle: Text(sub),
                  trailing: trailing,
                );
              },
            ),
    );
  }

  Widget staffList() {
    return RefreshIndicator(
      onRefresh: load,
      child: staff.isEmpty
          ? emptyList('No staff yet. Tap Add to create one.')
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: staff.length,
              itemBuilder: (ctx, i) {
                final s = staff[i];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.badge)),
                  title: Text(s['name'].toString()),
                  subtitle: Text(s['email'].toString()),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remove staff',
                    onPressed: () => confirmRemove(
                      s,
                      'Remove staff member?',
                      () => Api.removeStaff(s['id'] as int),
                    ),
                  ),
                );
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: widget.isAdmin ? 3 : 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.isAdmin ? 'Admin' : 'Staff'}: ${widget.name}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: load,
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () => goToLogin(context),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Pending (${pending.length})'),
              Tab(text: 'Residents (${active.length})'),
              if (widget.isAdmin) Tab(text: 'Staff (${staff.length})'),
            ],
          ),
        ),
        floatingActionButton: widget.isAdmin
            ? FloatingActionButton.extended(
                onPressed: showAddMenu,
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              )
            : null,
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: load, child: const Text('Retry')),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      Card(
                        margin: const EdgeInsets.all(12),
                        child: ListTile(
                          leading: const Icon(Icons.apartment),
                          title: Text('${society?['name'] ?? ''}'),
                          subtitle: Text('Society code: ${society?['code'] ?? ''}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.copy),
                            tooltip: 'Copy code',
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: '${society?['code'] ?? ''}'));
                              toast('Code copied');
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            residentList(pending, true),
                            residentList(active, false),
                            if (widget.isAdmin) staffList(),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

// ======================= ADD RESIDENT / STAFF (ADMIN ONLY) =======================
class AddPersonScreen extends StatefulWidget {
  final bool isStaff;
  const AddPersonScreen({super.key, required this.isStaff});

  @override
  State<AddPersonScreen> createState() => _AddPersonScreenState();
}

class _AddPersonScreenState extends State<AddPersonScreen> {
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
      setState(() => error = 'Fill all required fields (password: at least 4 characters)');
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
        child: Column(
          children: [
            formField(name, 'Full name'),
            if (!widget.isStaff) formField(flat, 'Flat number'),
            formField(phone, 'Phone (optional)', type: TextInputType.phone),
            formField(email, 'Email (used to log in)', type: TextInputType.emailAddress),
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
                child: Text(loading ? 'Please wait...' : 'Create account'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.isStaff
                  ? 'Staff can approve or reject join requests, but cannot add or remove members.'
                  : 'The resident is approved straight away and can log in with these details.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
