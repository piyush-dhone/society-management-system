import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/app_widgets.dart';

/// Temporary page for features that are not built yet.
/// Replace it in nav_items.dart with the real page when it is ready.
class PlaceholderPage extends StatelessWidget {
  final String title;
  final IconData icon;
  const PlaceholderPage({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return PagePanel(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.pink),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text('Coming soon', style: TextStyle(color: AppColors.hint)),
          ],
        ),
      ),
    );
  }
}
