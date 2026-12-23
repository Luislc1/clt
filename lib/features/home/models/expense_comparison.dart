class ExpenseComparison {
  const ExpenseComparison({required this.percent, required this.less});

  final int percent;
  final bool less;

  static ExpenseComparison? between({
    required int previousCents,
    required int currentCents,
    required bool previousTracked,
  }) {
    if (!previousTracked || previousCents <= 0 || currentCents <= 0) return null;
    final percent = ((currentCents - previousCents).abs() * 100 / previousCents).round();
    if (percent == 0) return null;
    return ExpenseComparison(percent: percent, less: currentCents < previousCents);
  }
}
