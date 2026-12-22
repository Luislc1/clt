/// Totais do mês (RF-08).
class MonthSummary {
  const MonthSummary({
    required this.incomeCents,
    required this.expenseCents,
    this.salaryCents,
    this.reserveCents = 0,
  });

  /// Receitas lançadas (renda extra, Pix recebido...), sem o salário.
  final int incomeCents;
  final int expenseCents;

  /// Salário informado para o mês; null se ainda não foi informado.
  final int? salaryCents;

  /// Guardado na reserva no mês (+) menos o retirado (−). Correções de total não contam.
  final int reserveCents;

  /// Saldo = salário + outras entradas − saídas − guardado na reserva.
  int get balanceCents => (salaryCents ?? 0) + incomeCents - expenseCents - reserveCents;

  MonthSummary withSalary(int? cents) => MonthSummary(
    incomeCents: incomeCents,
    expenseCents: expenseCents,
    salaryCents: cents,
    reserveCents: reserveCents,
  );

  MonthSummary withReserve(int cents) => MonthSummary(
    incomeCents: incomeCents,
    expenseCents: expenseCents,
    salaryCents: salaryCents,
    reserveCents: cents,
  );

  static const empty = MonthSummary(incomeCents: 0, expenseCents: 0);
}

/// Total de saídas de uma categoria no mês (RF-10).
class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.slug,
    required this.name,
    required this.icon,
    required this.totalCents,
  });
  final int categoryId;

  /// Define a cor fixa da categoria no gráfico.
  final String slug;
  final String name;
  final String icon;
  final int totalCents;
}
