/// Totais do mês (RF-08).
class MonthSummary {
  const MonthSummary({required this.incomeCents, required this.expenseCents, this.salaryCents});

  /// Receitas lançadas (renda extra, Pix recebido...), sem o salário.
  final int incomeCents;
  final int expenseCents;

  /// Salário informado para o mês; null se ainda não foi informado.
  final int? salaryCents;

  /// Saldo = salário + outras entradas − saídas.
  int get balanceCents => (salaryCents ?? 0) + incomeCents - expenseCents;

  MonthSummary withSalary(int? cents) =>
      MonthSummary(incomeCents: incomeCents, expenseCents: expenseCents, salaryCents: cents);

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
