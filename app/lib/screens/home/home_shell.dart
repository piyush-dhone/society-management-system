import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../services/api.dart';
import '../../widgets/app_widgets.dart';
import '../pages/profile_page.dart';
import 'nav_items.dart';

/// The base frame of the app after login:
///   top-left  : menu button (opens the side menu)
///   top-right : profile icon (small popup with profile + logout)
///   body      : the page chosen in the side menu
class HomeShell extends StatefulWidget {
  final SessionUser user;
  const HomeShell({super.key, required this.user});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final List<NavItem> items = navItemsFor(widget.user.role);
  int index = 0;

  @override
  void initState() {
    super.initState();
    _loadSociety();
  }

  /// Loads the society name once, so the side menu and pages can show it.
  Future<void> _loadSociety() async {
    try {
      final s = await Api.societyInfo();
      societyName.value = '${s['name'] ?? ''}';
    } catch (e) {
      if (e is ApiException && (e.status == 401 || e.status == 422)) {
        if (!mounted) return;
        await goToLogin(context);
      }
      // any other error: keep the default title
    }
  }

  Widget _buildDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(
                children: [
                  const CircleIcon(Icons.apartment, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ValueListenableBuilder<String>(
                          valueListenable: societyName,
                          builder: (context, name, _) => Text(
                            name.isEmpty ? 'Society Manager' : name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          '${widget.user.name} (${widget.user.roleLabel})',
                          style: const TextStyle(color: AppColors.ink),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white54, height: 1),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                itemCount: items.length,
                itemBuilder: (ctx, i) {
                  final item = items[i];
                  final selected = i == index;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      selected: selected,
                      selectedTileColor: Colors.white24,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: CircleIcon(item.icon, iconColor: AppColors.pink),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx); // close the menu
                        setState(() => index = i);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = items[index];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (ctx) => Center(
            child: CircleIconButton(
              icon: Icons.menu,
              tooltip: 'Menu',
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
        ),
        actions: [
          ProfileMenu(user: widget.user),
          const SizedBox(width: 12),
        ],
      ),
      drawer: _buildDrawer(),
      body: SafeArea(
        top: false,
        child: KeyedSubtree(
          key: ValueKey(item.label),
          child: item.builder(context, widget.user),
        ),
      ),
    );
  }
}

/// Small popup opened by the user icon on the top right.
/// To add another entry, add a PopupMenuItem and handle its value in onSelected.
class ProfileMenu extends StatelessWidget {
  final SessionUser user;
  const ProfileMenu({super.key, required this.user});

  Widget _row(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 20, color: AppColors.ink),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(color: AppColors.ink)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Account',
      offset: const Offset(0, 48),
      color: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 240),
      onSelected: (value) {
        if (value == 'profile') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfilePage(user: user)),
          );
        } else if (value == 'logout') {
          goToLogin(context);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                user.roleLabel,
                style: const TextStyle(color: AppColors.hint),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'profile',
          child: _row(Icons.person_outline, 'My profile'),
        ),
        PopupMenuItem<String>(
          value: 'logout',
          child: _row(Icons.logout, 'Logout'),
        ),
      ],
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: CircleIcon(Icons.person_outline),
      ),
    );
  }
}
