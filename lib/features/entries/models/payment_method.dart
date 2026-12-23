enum PaymentMethod {
  credit('credit', 'credito', 'Crédito'),
  debit('debit', 'debito', 'Débito'),
  pix('pix', 'pix', 'Pix'),
  cash('cash', 'dinheiro', 'Dinheiro'),
  other('other', 'outro', 'Outro');

  const PaymentMethod(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  static PaymentMethod? fromDb(String? v) =>
      v == null ? null : values.where((e) => e.db == v).firstOrNull;
  static PaymentMethod? fromAi(String? v) =>
      v == null ? null : values.where((e) => e.ai == v).firstOrNull;
}
