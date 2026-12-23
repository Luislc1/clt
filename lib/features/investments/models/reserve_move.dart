enum ReserveMove {
  deposit('deposit', 'guardar', 'Guardado'),

  withdraw('withdraw', 'retirar', 'Retirado'),

  adjust('adjust', 'definir', 'Total corrigido');

  const ReserveMove(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  static ReserveMove fromDb(String v) => values.firstWhere((e) => e.db == v);

  static ReserveMove fromAi(String? v) =>
      values.firstWhere((e) => e.ai == v, orElse: () => deposit);
}
