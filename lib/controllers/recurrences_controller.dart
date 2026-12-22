import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/recurrence_repository.dart';
import '../models/enums.dart';
import '../models/recurrence.dart';

class RecurrenceItem {
  const RecurrenceItem(this.recurrence, this.charged, {this.chargeThisMonth, this.lastMonth});
  final Recurrence recurrence;

  /// Meses já cobrados até hoje (em parcelados, é o número da parcela atual).
  final int charged;

  /// Dia da cobrança deste mês (no calendário); nulo se não cobra neste mês.
  final DateTime? chargeThisMonth;

  /// Parcelado: mês da última parcela ("termina em fev.").
  final DateTime? lastMonth;

  /// A cobrança deste mês já entrou (hoje ou antes).
  bool get launchedThisMonth {
    final d = chargeThisMonth;
    return d != null && !d.isAfter(Dates.today());
  }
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
    final thisMonth = Dates.refMonth(today);
    final monthEnd = Dates.lastDayOfMonth(today);
    final list = await _repo.active();
    items = [
      for (final r in list)
        RecurrenceItem(
          r,
          _repo.engine.dueOccurrences(r, today).length,
          chargeThisMonth: _repo.engine
              .dueOccurrences(r, monthEnd)
              .where((o) => o.refMonth == thisMonth)
              .firstOrNull
              ?.date,
          lastMonth: r.kind == RecurrenceKind.installment && r.totalInstallments != null
              ? Dates.addMonths(_repo.engine.firstChargeMonth(r), r.totalInstallments! - 1)
              : null,
        ),
    ];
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
