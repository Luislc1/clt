import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/features/home/models/category_total.dart';

String percentOfTotal(int cents, int totalCents) {
  if (totalCents <= 0) return '0%';
  final p = cents * 100 / totalCents;
  return p > 0 && p < 1 ? '<1%' : '${p.round()}%';
}

Color barColor(AppPalette p, String? slug, {bool other = false}) =>
    other ? p.chartOther : p.categoryColor(slug);

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.icon, required this.color, this.size = 40});

  final String? icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    alignment: Alignment.center,
    child: Icon(categoryIconData(icon), size: size * 0.52, color: color),
  );
}

class CategoryLegendRow extends StatelessWidget {
  const CategoryLegendRow({super.key, required this.total, required this.totalCents, this.onTap});

  final CategoryTotal total;
  final int totalCents;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final percent = percentOfTotal(total.totalCents, totalCents);
    return Semantics(
      button: onTap != null,
      label: '${total.name}: ${Money.format(total.totalCents)}, $percent das saídas',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              CategoryIcon(icon: total.icon, slug: total.slug, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(total.name, style: context.text.bodyM, overflow: TextOverflow.ellipsis),
              ),
              Text(Money.format(total.totalCents), style: AppText.moneyS),
              SizedBox(
                width: 48,
                child: Text(
                  percent,
                  textAlign: TextAlign.right,
                  style: AppText.moneyS.copyWith(color: p.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
