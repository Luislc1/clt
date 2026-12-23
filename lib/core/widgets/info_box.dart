import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';

class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.icon, required this.child, this.iconColor});

  final IconData icon;
  final Widget child;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      decoration: BoxDecoration(color: p.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor ?? p.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: DefaultTextStyle.merge(
              style: context.text.bodyM.copyWith(color: p.textSecondary),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
