import 'package:sqflite/sqflite.dart';

import '../../core/utils/dates.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import '../../models/recurrence.dart';
import '../../services/recurrence_engine.dart';
import '../database/app_database.dart';

class RecurrenceRepository {
  RecurrenceRepository(AppDatabase database, {this.engine = const RecurrenceEngine()})
    : _db = database.db;

  final Database _db;

  /// Regras puras de recorrência (também usadas pelo controller para o progresso).
  final RecurrenceEngine engine;

  static const _select = '''
    SELECT r.*, c.name AS category_name, c.icon AS category_icon, c.slug AS category_slug
    FROM recurrences r JOIN categories c ON c.id = r.category_id
  ''';

  Future<int> insert(Recurrence r) => _db.insert('recurrences', r.toMap());

  /// Atualiza valor e dia de cobrança (tela Custos fixos). Vale para os próximos lançamentos.
  /// A data inicial passa a ser o dia 1 do mês da primeira cobrança, para que trocar o dia
  /// não mude a numeração das parcelas nem crie cobrança num mês anterior.
  Future<void> updateAmountAndDay(
    Recurrence r, {
    required int amountCents,
    required int billingDay,
  }) => _db.update(
    'recurrences',
    {
      'amount_cents': amountCents,
      // A 1ª parcela com arredondamento só faz sentido com o valor original.
      if (amountCents != r.amountCents) 'first_amount_cents': null,
      'billing_day': billingDay,
      'start_date': Dates.toIso(engine.firstChargeMonth(r)),
    },
    where: 'id = ?',
    whereArgs: [r.id],
  );

  /// Recorrências que aparecem em "Custos fixos": ativas e não canceladas.
  Future<List<Recurrence>> active() async {
    final rows = await _db.rawQuery(
      '$_select WHERE r.active = 1 AND r.end_date IS NULL ORDER BY r.billing_day, r.description',
    );
    return rows.map(Recurrence.fromMap).toList();
  }

  Future<Recurrence?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE r.id = ?', [id]);
    return rows.isEmpty ? null : Recurrence.fromMap(rows.first);
  }

  /// Cancela: deixa de lançar a partir do mês seguinte e mantém o histórico (RF-06, RN-08).
  /// A cobrança do mês atual ainda entra se o dia dela não tiver passado.
  Future<void> cancel(int id, DateTime today) => _db.update(
    'recurrences',
    {'end_date': Dates.toIso(Dates.lastDayOfMonth(today))},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Lança todos os meses devidos de todas as recorrências ativas (inclusive canceladas que
  /// ainda têm cobrança no mês corrente). Idempotente: cada mês é lançado uma única vez.
  /// Retorna quantos lançamentos foram criados.
  Future<int> materializeDue(DateTime today) async {
    final rows = await _db.rawQuery('$_select WHERE r.active = 1');
    final list = rows.map(Recurrence.fromMap).toList();
    final todayDay = DateTime(today.year, today.month, today.day);
    var created = 0;

    await _db.transaction((txn) async {
      for (final r in list) {
        final due = engine.dueOccurrences(r, todayDay);
        final pending = due.where(
          (o) => r.lastRefMonth == null || o.refMonth.compareTo(r.lastRefMonth!) > 0,
        );

        for (final o in pending) {
          // UNIQUE(recurrence_id, ref_month) + IGNORE: proteção extra contra duplicidade (RN-07).
          final id = await txn.insert(
            'entries',
            _entryFor(r, o).toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          if (id > 0) created++;
        }

        final values = <String, Object?>{};
        if (due.isNotEmpty && due.last.refMonth != r.lastRefMonth) {
          values['last_ref_month'] = due.last.refMonth;
        }
        final installmentsDone =
            r.kind == RecurrenceKind.installment &&
            r.totalInstallments != null &&
            due.isNotEmpty &&
            due.last.installmentNumber == r.totalInstallments;
        final cancelledAndOver = r.endDate != null && todayDay.isAfter(r.endDate!);
        if (installmentsDone || cancelledAndOver) values['active'] = 0;

        if (values.isNotEmpty) {
          await txn.update('recurrences', values, where: 'id = ?', whereArgs: [r.id]);
        }
      }
    });
    return created;
  }

  /// Ids das recorrências que têm lançamento no mês (AAAA-MM). Um mês excluído pela pessoa
  /// não volta sozinho (RF-09), então "já passou o dia" não quer dizer "foi lançado".
  Future<Set<int>> launchedIn(String refMonth) async {
    final rows = await _db.rawQuery(
      'SELECT DISTINCT recurrence_id FROM entries '
      'WHERE ref_month = ? AND recurrence_id IS NOT NULL',
      [refMonth],
    );
    return {for (final row in rows) row['recurrence_id'] as int};
  }

  /// Lança de novo a cobrança deste mês que foi excluída ("Lançar em dezembro").
  /// Retorna falso se o dia ainda não chegou ou se o mês já está lançado.
  Future<bool> launchThisMonth(Recurrence r, DateTime today) async {
    final day = DateTime(today.year, today.month, today.day);
    final month = Dates.refMonth(day);
    final o = engine.dueOccurrences(r, day).where((o) => o.refMonth == month).firstOrNull;
    if (o == null) return false;
    final id = await _db.insert(
      'entries',
      _entryFor(r, o).toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return id > 0;
  }

  static Entry _entryFor(Recurrence r, Occurrence o) => Entry(
    type: EntryType.expense,
    amountCents: o.amountCents,
    description: r.description,
    place: r.place,
    date: o.date,
    categoryId: r.categoryId,
    customCategory: r.customCategory,
    channel: r.channel,
    paymentMethod: r.paymentMethod,
    recurrenceId: r.id,
    installmentNumber: o.installmentNumber,
    refMonth: o.refMonth,
    source: EntrySource.recurrence,
  );
}
