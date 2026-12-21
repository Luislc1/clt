/// Enums do domínio. `db` é o valor salvo no SQLite; `ai` é o valor usado no JSON do Gemini.
library;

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

enum Channel {
  inPerson('in_person', 'presencial', 'Presencial'),
  online('online', 'online', 'Online');

  const Channel(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  static Channel fromDb(String v) => values.firstWhere((e) => e.db == v);
  static Channel fromAi(String? v) => values.firstWhere((e) => e.ai == v, orElse: () => inPerson);
}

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

/// `none` existe só no rascunho; não é salvo na tabela `recurrences`.
enum RecurrenceKind {
  none('none', 'nenhuma', 'Não repete'),
  subscription('subscription', 'assinatura', 'Assinatura'),
  fixedBill('fixed_bill', 'conta_fixa', 'Conta fixa'),
  installment('installment', 'parcelado', 'Parcelado');

  const RecurrenceKind(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  bool get isRecurring => this != none;

  static RecurrenceKind fromDb(String v) => values.firstWhere((e) => e.db == v);
  static RecurrenceKind fromAi(String? v) =>
      values.firstWhere((e) => e.ai == v, orElse: () => none);
}

enum EntrySource {
  voice('voice'),
  manual('manual'),
  recurrence('recurrence');

  const EntrySource(this.db);
  final String db;

  static EntrySource fromDb(String v) => values.firstWhere((e) => e.db == v);
}
