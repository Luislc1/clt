class MonthSummary {
  const MonthSummary({
    required this.incomeCents,
    required this.expenseCents,
    this.salaryCents,
    this.reserveCents = 0,
  });

  final int incomeCents;
  final int expenseCents;

  final int? salaryCents;

  final int reserveCents;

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
