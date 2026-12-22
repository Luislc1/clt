import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Mapeia o nome salvo em `categories.icon` para um ícone em traço (mídia kit v2).
IconData categoryIconData(String? name) => switch (name) {
  'restaurant' => Icons.restaurant_rounded,
  'shopping_cart' => Icons.shopping_cart_outlined,
  'directions_car' => Icons.directions_car_outlined,
  'home' => Icons.home_outlined,
  'receipt_long' => Icons.receipt_long_outlined,
  'favorite' => Icons.favorite_border_rounded,
  'school' => Icons.school_outlined,
  'celebration' => Icons.celebration_outlined,
  'shopping_bag' => Icons.shopping_bag_outlined,
  'subscriptions' => Icons.subscriptions_outlined,
  'checkroom' => Icons.checkroom_outlined,
  'pets' => Icons.pets_outlined,
  'spa' => Icons.spa_outlined,
  'payments' => Icons.payments_outlined,
  'trending_up' => Icons.trending_up_rounded,
  'label' => Icons.label_outline_rounded,
  _ => Icons.more_horiz_rounded,
};

/// Ícone da categoria num quadrado com o tom claro dela ("cor forte no gráfico, tom claro
/// no ícone"). A cor segue a categoria em toda tela.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.icon, this.slug, this.size = 42});

  final String? icon;

  /// Slug da categoria: define o tom. Sem slug, usa o tom de "Outro".
  final String? slug;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = context.palette.tone(slug);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: tone.tint, borderRadius: BorderRadius.circular(size * 0.32)),
      alignment: Alignment.center,
      child: Icon(categoryIconData(icon), size: size * 0.48, color: tone.icon),
    );
  }
}

/// Chip da categoria: tom claro com o nome na cor dela ("Transporte").
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.label, this.icon, this.slug});

  final String label;
  final String? icon;
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final tone = context.palette.tone(slug);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
      decoration: BoxDecoration(color: tone.tint, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(categoryIconData(icon), size: 16, color: tone.icon),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: AppText.bodyL.copyWith(
                color: tone.icon,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Valor com cor semântica: saída em vermelho-tijolo, entrada em verde.
class MoneyText extends StatelessWidget {
  const MoneyText(this.text, {super.key, required this.isExpense, this.style = AppText.moneyS});

  final String text;
  final bool isExpense;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style.copyWith(color: isExpense ? context.palette.expense : context.palette.income),
  );
}
