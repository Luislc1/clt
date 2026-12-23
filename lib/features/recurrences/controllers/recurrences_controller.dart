import 'package:flutter/foundation.dart';

import 'package:clt/core/events/data_changes.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_item.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/services/recurrence_engine.dart';

class RecurrencesController extends ChangeNotifier {
  RecurrencesController(this._repository, this._changes, {this._engine = const RecurrenceEngine()});

  final RecurrenceRepository _repository;
  final DataChangeNotifier _changes;
  final RecurrenceEngine _engine;

  List<RecurrenceItem> items = const [];
  bool loading = true;

  int get monthlyTotalCents => items.fold(0, (sum, i) => sum + i.recurrence.amountCents);

  List<RecurrenceItem> byKind(RecurrenceKind kind) =>
      items.where((i) => i.recurrence.kind == kind).toList();

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final today = Dates.today();
    final thisMonth = Dates.refMonth(today);
    final recurrences = await _repository.active();
    final launched = await _repository.launchedIn(thisMonth);
    items = [for (final r in recurrences) _itemOf(r, today, thisMonth, launched)];
    loading = false;
    notifyListeners();
  }

  Future<bool> launchThisMonth(Recurrence recurrence) async {
    final launched = await _repository.launchThisMonth(recurrence, Dates.today());
    await _afterWrite();
    return launched;
  }

  Future<void> cancel(int id) async {
    await _repository.cancel(id, Dates.today());
    await _afterWrite();
  }

  Future<void> updateAmountAndDay(
    Recurrence recurrence, {
    required int amountCents,
    required int billingDay,
  }) async {
    await _repository.updateAmountAndDay(
      recurrence,
      amountCents: amountCents,
      billingDay: billingDay,
    );
    await _repository.materializeDue(Dates.today());
    await _afterWrite();
  }

  Future<void> _afterWrite() async {
    _changes.dataChanged();
    await load();
  }

  RecurrenceItem _itemOf(Recurrence r, DateTime today, String thisMonth, Set<int> launched) {
    final monthEnd = Dates.lastDayOfMonth(today);
    final total = r.totalInstallments;
    return RecurrenceItem(
      r,
      _engine.dueOccurrences(r, today).length,
      chargeThisMonth: _engine
          .dueOccurrences(r, monthEnd)
          .where((o) => o.refMonth == thisMonth)
          .firstOrNull
          ?.date,
      lastMonth: r.kind == RecurrenceKind.installment && total != null
          ? Dates.addMonths(_engine.firstChargeMonth(r), total - 1)
          : null,
      launched: launched.contains(r.id),
    );
  }
}
