import 'package:material_ui/material_ui.dart';

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = 42,
    this.border,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(size * 0.32),
      border: border == null ? null : Border.all(color: border!),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: size * 0.48, color: foreground),
  );
}
