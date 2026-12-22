import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/recurrence_repository.dart';
import '../models/enums.dart';
import '../models/recurrence.dart';

class RecurrenceItem {
  const RecurrenceItem(
    this.recurrence,
    this.charged, {
    this.chargeThisMonth,
    this.lastMonth,
    this.launched = false,
  });
  final Recurrence recurrence;

  /// Meses já cobrados até hoje (em parcelados, é o número da parcela atual).
  final int charged;

  /// Dia da cobrança deste mês (no calendário); nulo se não cobra neste mês.
  final DateTime? chargeThisMonth;

  /// Parcelado: mês da última parcela ("termina em fev.").
  final DateTime? lastMonth;

  /// Existe lançamento deste mês no histórico.
  final bool launched;

  /// O dia da cobrança deste mês já chegou (hoje ou antes).
  bool get dueThisMonth {
    final d = chargeThisMonth;
    return d != null && !d.isAfter(Dates.today());
  }

  /// O dia já chegou, mas o lançamento do mês não existe: foi excluído no histórico.
  bool get missingThisMonth => dueThisMonth && !launched;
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
    final launched = await _repo.launchedIn(thisMonth);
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
          launched: launched.contains(r.id),
        ),
    ];
    loading = false;
    notifyListeners();
  }

  /// Lança de novo a cobrança deste mês que foi excluída.
  Future<bool> launchThisMonth(Recurrence r) async {
    final ok = await _repo.launchThisMonth(r, Dates.today());
    await load();
    return ok;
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
