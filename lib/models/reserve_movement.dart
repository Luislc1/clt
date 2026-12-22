import '../core/utils/dates.dart';

/// Tipo de movimento da reserva de emergência.
enum ReserveMove {
  /// Guardou dinheiro (sai do saldo do mês).
  deposit('deposit', 'guardar', 'Guardado'),

  /// Tirou dinheiro (volta para o saldo do mês).
  withdraw('withdraw', 'retirar', 'Retirado'),

  /// Corrigiu o total ("minha reserva tem 10 mil"). Não mexe no saldo do mês.
  adjust('adjust', 'definir', 'Total corrigido');

  const ReserveMove(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  static ReserveMove fromDb(String v) => values.firstWhere((e) => e.db == v);

  static ReserveMove fromAi(String? v) =>
      values.firstWhere((e) => e.ai == v, orElse: () => deposit);
}

/// Um movimento da reserva. [amountCents] tem sinal: + entra, − sai.
class ReserveMovement {
  const ReserveMovement({
    this.id,
    required this.kind,
    required this.amountCents,
    required this.date,
    this.note,
    this.byVoice = false,
    this.createdAt,
  });

  final int? id;
  final ReserveMove kind;
  final int amountCents;
  final DateTime date;
  final String? note;

  /// Feito por voz ("coloquei 500 na reserva"): o histórico mostra "por voz".
  final bool byVoice;
  final DateTime? createdAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'kind': kind.db,
    'amount_cents': amountCents,
    'date': Dates.toIso(date),
    'note': note,
    'source': byVoice ? 'voice' : 'manual',
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
  };

  factory ReserveMovement.fromMap(Map<String, Object?> m) => ReserveMovement(
    id: m['id'] as int?,
    kind: ReserveMove.fromDb(m['kind'] as String),
    amountCents: m['amount_cents'] as int,
    date: Dates.fromIso(m['date'] as String),
    note: m['note'] as String?,
    byVoice: m['source'] == 'voice',
    createdAt: DateTime.tryParse(m['created_at'] as String? ?? ''),
  );
}
