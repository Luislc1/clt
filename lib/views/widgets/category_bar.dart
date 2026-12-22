import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/money.dart';
import '../../models/summary.dart';
import 'category_icon.dart';

/// Barra proporcional de uma categoria com valor e percentual (RF-10).
class CategoryBar extends StatelessWidget {
  const CategoryBar({super.key, required this.total, required this.percent, this.onTap});

  final CategoryTotal total;
  final double percent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pct = percent < 1 && percent > 0 ? '<1%' : '${percent.round()}%';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              CategoryIcon(icon: total.icon, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            total.name,
                            style: context.text.bodyM,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(pct, style: AppText.moneyS.copyWith(color: context.palette.textMuted)),
                        const SizedBox(width: 10),
                        Text(Money.format(total.totalCents), style: AppText.moneyS),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: percent / 100,
                        minHeight: 5,
                        semanticsLabel: '${total.name}: $pct das saídas',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
