import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/investments/models/reserve_move.dart';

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
