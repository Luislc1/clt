enum DraftAction {
  entry('lancamento'),
  cancelFixed('cancelar_fixo'),
  reserve('reserva');

  const DraftAction(this.ai);
  final String ai;

  static DraftAction fromAi(String? v) => values.firstWhere((e) => e.ai == v, orElse: () => entry);
}
