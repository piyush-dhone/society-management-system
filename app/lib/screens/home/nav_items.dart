import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../pages/dashboard_page.dart';
import '../pages/members_page.dart';
import '../pages/placeholder_page.dart';

/// One entry in the side menu.
class NavItem {
  final String label;
  final IconData icon;
  final Set<String> roles; // which roles can see it
  final Widget Function(BuildContext context, SessionUser user) builder;
  const NavItem({
    required this.label,
    required this.icon,
    required this.roles,
    required this.builder,
  });
}

const _everyone = {'admin', 'staff', 'resident'};
const _managers = {'admin', 'staff'};

// ==========================================================================
//  TEAM: to add a feature to the app, add ONE entry to this list.
//  1. Build your page widget in screens/pages/your_page.dart
//  2. Replace the PlaceholderPage below with your page (or add a new NavItem)
//  The side menu, top bar and profile popup are handled by home_shell.dart.
// ==========================================================================
final List<NavItem> allNavItems = [
  NavItem(
    label: 'Home',
    icon: Icons.grid_view_rounded,
    roles: _everyone,
    builder: (c, u) => DashboardPage(user: u),
  ),
  NavItem(
    label: 'Members',
    icon: Icons.groups_outlined,
    roles: _managers,
    builder: (c, u) => MembersPage(user: u),
  ),
  NavItem(
    label: 'Announcements',
    icon: Icons.notifications_none_rounded,
    roles: _everyone,
    builder: (c, u) => const PlaceholderPage(
      title: 'Announcements',
      icon: Icons.notifications_none_rounded,
    ),
  ),
  NavItem(
    label: 'Maintenance',
    icon: Icons.pie_chart_outline_rounded,
    roles: _everyone,
    builder: (c, u) => const PlaceholderPage(
      title: 'Maintenance',
      icon: Icons.pie_chart_outline_rounded,
    ),
  ),
  NavItem(
    label: 'Complaints',
    icon: Icons.report_problem_outlined,
    roles: _everyone,
    builder: (c, u) => const PlaceholderPage(
      title: 'Complaints',
      icon: Icons.report_problem_outlined,
    ),
  ),
  NavItem(
    label: 'Events',
    icon: Icons.event_outlined,
    roles: _everyone,
    builder: (c, u) => const PlaceholderPage(
      title: 'Events',
      icon: Icons.event_outlined,
    ),
  ),
  NavItem(
    label: 'Visitors',
    icon: Icons.how_to_reg_outlined,
    roles: _everyone,
    builder: (c, u) => const PlaceholderPage(
      title: 'Visitors',
      icon: Icons.how_to_reg_outlined,
    ),
  ),
  NavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    roles: _everyone,
    builder: (c, u) => const PlaceholderPage(
      title: 'Settings',
      icon: Icons.settings_outlined,
    ),
  ),
];

List<NavItem> navItemsFor(String role) =>
    allNavItems.where((i) => i.roles.contains(role)).toList();
