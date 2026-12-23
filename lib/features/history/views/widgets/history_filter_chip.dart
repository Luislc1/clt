import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/features/categories/views/category_icon.dart';

class HistoryFilterChip extends StatelessWidget {
  const HistoryFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.slug,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? icon;
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = slug == null && icon == null ? null : p.tone(slug);
    final fill = selected ? p.ink : (tone?.tint ?? p.surface);
    final fg = selected ? p.onInk : (tone?.icon ?? p.textPrimary);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: fill,
          shape: StadiumBorder(
            side: BorderSide(color: tone == null && !selected ? p.border : Colors.transparent),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(categoryIconData(icon), size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppText.bodyM.copyWith(color: fg, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
