import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/occurrence.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/services/recurrence_engine.dart';

class SqliteRecurrenceRepository implements RecurrenceRepository {
  SqliteRecurrenceRepository(AppDatabase database, {this._engine = const RecurrenceEngine()})
    : _db = database.db;

  final Database _db;
  final RecurrenceEngine _engine;

  static const _select = '''
    SELECT r.*, c.name AS category_name, c.icon AS category_icon, c.slug AS category_slug
    FROM recurrences r JOIN categories c ON c.id = r.category_id
  ''';

  @override
  Future<int> insert(Recurrence recurrence) => _db.insert('recurrences', recurrence.toMap());

  @override
  Future<void> updateAmountAndDay(
    Recurrence recurrence, {
    required int amountCents,
    required int billingDay,
  }) => _db.update(
    'recurrences',
    {
      'amount_cents': amountCents,
      if (amountCents != recurrence.amountCents) 'first_amount_cents': null,
      'billing_day': billingDay,
      'start_date': Dates.toIso(_engine.firstChargeMonth(recurrence)),
    },
    where: 'id = ?',
    whereArgs: [recurrence.id],
  );

  @override
  Future<List<Recurrence>> active() async {
    final rows = await _db.rawQuery(
      '$_select WHERE r.active = 1 AND r.end_date IS NULL ORDER BY r.billing_day, r.description',
    );
    return rows.map(Recurrence.fromMap).toList();
  }

  @override
  Future<void> cancel(int id, DateTime today) => _db.update(
    'recurrences',
    {'end_date': Dates.toIso(Dates.lastDayOfMonth(today))},
    where: 'id = ?',
    whereArgs: [id],
  );

  @override
  Future<int> materializeDue(DateTime today) async {
    final rows = await _db.rawQuery('$_select WHERE r.active = 1');
    final recurrences = rows.map(Recurrence.fromMap).toList();
    final todayDay = DateTime(today.year, today.month, today.day);
    var created = 0;

    await _db.transaction((txn) async {
      for (final recurrence in recurrences) {
        final due = _engine.dueOccurrences(recurrence, todayDay);
        final lastMonth = recurrence.lastRefMonth;
        final pending = due.where((o) => lastMonth == null || o.refMonth.compareTo(lastMonth) > 0);

        for (final occurrence in pending) {
          final id = await txn.insert(
            'entries',
            _entryFor(recurrence, occurrence).toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          if (id > 0) created++;
        }

        final values = _progressOf(recurrence, due, todayDay);
        if (values.isNotEmpty) {
          await txn.update('recurrences', values, where: 'id = ?', whereArgs: [recurrence.id]);
        }
      }
    });
    return created;
  }

  Map<String, Object?> _progressOf(Recurrence r, List<Occurrence> due, DateTime today) {
    final values = <String, Object?>{};
    if (due.isNotEmpty && due.last.refMonth != r.lastRefMonth) {
      values['last_ref_month'] = due.last.refMonth;
    }
    final installmentsDone =
        r.kind == RecurrenceKind.installment &&
        r.totalInstallments != null &&
        due.isNotEmpty &&
        due.last.installmentNumber == r.totalInstallments;
    final cancelledAndOver = r.endDate != null && today.isAfter(r.endDate!);
    if (installmentsDone || cancelledAndOver) values['active'] = 0;
    return values;
  }

  @override
  Future<Set<int>> launchedIn(String refMonth) async {
    final rows = await _db.rawQuery(
      'SELECT DISTINCT recurrence_id FROM entries '
      'WHERE ref_month = ? AND recurrence_id IS NOT NULL',
      [refMonth],
    );
    return {for (final row in rows) row['recurrence_id'] as int};
  }

  @override
  Future<bool> launchThisMonth(Recurrence recurrence, DateTime today) async {
    final day = DateTime(today.year, today.month, today.day);
    final month = Dates.refMonth(day);
    final occurrence = _engine
        .dueOccurrences(recurrence, day)
        .where((o) => o.refMonth == month)
        .firstOrNull;
    if (occurrence == null) return false;
    final id = await _db.insert(
      'entries',
      _entryFor(recurrence, occurrence).toMap(),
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
