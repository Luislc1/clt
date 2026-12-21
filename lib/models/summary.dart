/// Totais do mês (RF-08).
class MonthSummary {
  const MonthSummary({required this.incomeCents, required this.expenseCents});
  final int incomeCents;
  final int expenseCents;
  int get balanceCents => incomeCents - expenseCents;
  static const empty = MonthSummary(incomeCents: 0, expenseCents: 0);
}

/// Total de saídas de uma categoria no mês (RF-10).
class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.totalCents,
  });
  final int categoryId;
  final String name;
  final String icon;
  final int totalCents;
}
