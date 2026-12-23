enum EntryType {
  expense('expense', 'despesa', 'Despesa'),
  income('income', 'receita', 'Receita');

  const EntryType(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  static EntryType fromDb(String v) => values.firstWhere((e) => e.db == v);
  static EntryType fromAi(String? v) => values.firstWhere((e) => e.ai == v, orElse: () => expense);
}
