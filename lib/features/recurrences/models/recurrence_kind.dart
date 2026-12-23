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
