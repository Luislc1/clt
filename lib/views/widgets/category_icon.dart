import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Mapeia o nome salvo em `categories.icon` para um ícone do Material.
IconData categoryIconData(String? name) => switch (name) {
  'restaurant' => Icons.restaurant_rounded,
  'shopping_cart' => Icons.shopping_cart_rounded,
  'directions_car' => Icons.directions_car_rounded,
  'home' => Icons.home_rounded,
  'receipt_long' => Icons.receipt_long_rounded,
  'favorite' => Icons.favorite_rounded,
  'school' => Icons.school_rounded,
  'celebration' => Icons.celebration_rounded,
  'shopping_bag' => Icons.shopping_bag_rounded,
  'subscriptions' => Icons.subscriptions_rounded,
  'checkroom' => Icons.checkroom_rounded,
  'pets' => Icons.pets_rounded,
  'spa' => Icons.spa_rounded,
  'payments' => Icons.payments_rounded,
  'trending_up' => Icons.trending_up_rounded,
  'label' => Icons.label_rounded,
  _ => Icons.more_horiz_rounded,
};

class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.icon, this.size = 40});

  final String? icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: context.palette.surfaceRaised,
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    alignment: Alignment.center,
    child: Icon(categoryIconData(icon), size: size * 0.5, color: context.palette.accentText),
  );
}

/// Valor com cor semântica: saída em coral, entrada em verde.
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
