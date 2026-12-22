import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/recurrence_repository.dart';
import '../models/enums.dart';
import '../models/recurrence.dart';

class RecurrenceItem {
  const RecurrenceItem(this.recurrence, this.charged);
  final Recurrence recurrence;

  /// Meses já cobrados até hoje (em parcelados, é o número da parcela atual).
  final int charged;
}

/// Custos fixos: assinaturas, contas fixas e parcelas ativas (RF-06).
class RecurrencesController extends ChangeNotifier {
  RecurrencesController(this._repo);

  final RecurrenceRepository _repo;

  List<RecurrenceItem> items = const [];
  bool loading = true;

  /// Total mensal comprometido.
  int get monthlyTotalCents => items.fold(0, (sum, i) => sum + i.recurrence.amountCents);

  List<RecurrenceItem> byKind(RecurrenceKind kind) =>
      items.where((i) => i.recurrence.kind == kind).toList();

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final today = Dates.today();
    final list = await _repo.active();
    items = [for (final r in list) RecurrenceItem(r, _repo.engine.dueOccurrences(r, today).length)];
    loading = false;
    notifyListeners();
  }

  Future<void> cancel(int id) async {
    await _repo.cancel(id, Dates.today());
    await load();
  }

  Future<void> updateAmountAndDay(
    Recurrence r, {
    required int amountCents,
    required int billingDay,
  }) async {
    await _repo.updateAmountAndDay(r, amountCents: amountCents, billingDay: billingDay);
    // Se o novo dia já passou neste mês, lança agora.
    await _repo.materializeDue(Dates.today());
    await load();
  }
}
