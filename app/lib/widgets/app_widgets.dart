import 'package:flutter/material.dart';
import '../core/theme.dart';

/// White rounded text field used on every form.
Widget formField(
  TextEditingController c,
  String label, {
  bool obscure = false,
  TextInputType? type,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      obscureText: obscure,
      keyboardType: type,
      style: const TextStyle(color: AppColors.ink),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.hint),
        floatingLabelStyle: const TextStyle(color: AppColors.primary),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.pink, width: 2),
        ),
      ),
    ),
  );
}

/// Red message box, readable on the purple background.
class ErrorBanner extends StatelessWidget {
  final String text;
  const ErrorBanner(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE3E3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: const TextStyle(color: Color(0xFF8A1C1C))),
      );
}

/// Big light rounded panel for a whole page's content.
/// Every page sits on the purple background, so wrap page content in this.
class PagePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const PagePanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Smaller light card for blocks inside a page.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        child: Padding(padding: padding, child: child),
      );
}

/// An icon on a white circle (like the GPay and Gallery icons on a phone).
class CircleIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color iconColor;
  const CircleIcon(
    this.icon, {
    super.key,
    this.size = 40,
    this.iconColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: size * 0.55, color: iconColor),
      );
}

/// Tappable CircleIcon (used for the menu button in the top bar).
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: CircleIcon(icon, size: size),
          ),
        ),
      );
}

/// "2027-01-05" or a timestamp shown as "5 Jan 2027".
String niceDate(Object? iso) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final d = DateTime.parse('$iso').toLocal();
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// One item in any list: icon, title, optional tag, text and details.
class RecordCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? tag;
  final Color tagColor;
  final String body;
  final List<String> details;
  final Widget? trailing;
  const RecordCard({
    super.key,
    required this.icon,
    required this.title,
    this.tag,
    this.tagColor = AppColors.primary,
    this.body = '',
    this.details = const [],
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleIcon(icon, size: 38, iconColor: AppColors.pink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                if (tag != null)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: tagColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(tag!,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12)),
                  ),
                if (body.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(body,
                        style: const TextStyle(color: AppColors.ink)),
                  ),
                for (final line in details)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(line,
                        style: const TextStyle(
                            color: AppColors.hint, fontSize: 13)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Friendly message for an empty list.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(40),
        child: Column(children: [
          CircleIcon(icon, size: 64),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.hint)),
        ]),
      );
}
