import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';
import 'add_person_page.dart';

/// Admin and staff: pending requests, approved residents and (admin only) staff.
///   admin : approve, reject, remove residents, add residents, manage staff
///   staff : approve and reject pending requests only
class MembersPage extends StatefulWidget {
  final SessionUser user;
  const MembersPage({super.key, required this.user});

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  List<Map<String, dynamic>> pending = [];
  List<Map<String, dynamic>> active = [];
  List<Map<String, dynamic>> staff = [];
  bool loading = true;
  String? error;

  bool get isAdmin => widget.user.isAdmin;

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
      final p = await Api.residents(status: 'pending');
      final a = await Api.residents(status: 'active');
      final st = isAdmin ? await Api.staff() : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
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
      MaterialPageRoute(builder: (_) => AddPersonPage(isStaff: isStaff)),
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
          Center(child: Text(text, style: const TextStyle(color: AppColors.hint))),
        ],
      );

  Widget residentList(List<Map<String, dynamic>> items, bool isPending) {
    return RefreshIndicator(
      onRefresh: load,
      child: items.isEmpty
          ? emptyList(
              isPending ? 'No pending requests' : 'No approved residents yet')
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
                } else if (isAdmin) {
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
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: Text(r['name'].toString().substring(0, 1).toUpperCase()),
                  ),
                  title: Text(
                    r['name'].toString(),
                    style: const TextStyle(color: AppColors.ink),
                  ),
                  subtitle: Text(
                    sub,
                    style: const TextStyle(color: AppColors.hint),
                  ),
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
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.badge),
                  ),
                  title: Text(
                    s['name'].toString(),
                    style: const TextStyle(color: AppColors.ink),
                  ),
                  subtitle: Text(
                    s['email'].toString(),
                    style: const TextStyle(color: AppColors.hint),
                  ),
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

  Widget body() {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ErrorBanner(error!),
              FilledButton(onPressed: load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    return TabBarView(
      children: [
        residentList(pending, true),
        residentList(active, false),
        if (isAdmin) staffList(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: isAdmin ? 3 : 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: isAdmin
            ? FloatingActionButton.extended(
                onPressed: showAddMenu,
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              )
            : null,
        body: PagePanel(
          child: Column(
            children: [
              TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.hint,
                indicatorColor: AppColors.pink,
                tabs: [
                  Tab(text: 'Pending (${pending.length})'),
                  Tab(text: 'Residents (${active.length})'),
                  if (isAdmin) Tab(text: 'Staff (${staff.length})'),
                ],
              ),
              Expanded(child: body()),
            ],
          ),
        ),
      ),
    );
  }
}
