import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/entry_repository.dart';
import '../data/repositories/recurrence_repository.dart';
import '../data/repositories/reserve_repository.dart';
import '../data/repositories/salary_repository.dart';
import '../models/entry.dart';
import '../models/recurrence.dart';
import '../models/summary.dart';
import 'history_controller.dart' show DayGroup;

/// Próxima cobrança de um custo fixo ("Próximo: Aluguel, dia 10").
class NextCharge {
  const NextCharge(this.recurrence, this.date);
  final Recurrence recurrence;
  final DateTime date;
}

/// Gastos de agora comparados com o mês anterior ("Você gastou 18% menos que em novembro").
class ExpenseComparison {
  const ExpenseComparison({required this.percent, required this.less});
  final int percent;
  final bool less;
}

/// Tela inicial: o que sobrou no mês, custos fixos, reserva, para onde foi o dinheiro e os
/// últimos lançamentos (RF-08, RF-10).
class HomeController extends ChangeNotifier {
  HomeController(this._entries, this._recurrences, this._salaries, this._reserve);

  final EntryRepository _entries;
  final RecurrenceRepository _recurrences;
  final SalaryRepository _salaries;
  final ReserveRepository _reserve;

  /// Quantos lançamentos a tela inicial mostra antes do "Ver todos".
  static const latestCount = 8;

  /// Fatias de "Para onde foi": até 5 categorias; com mais, as 4 maiores e "Outras".
  static const spendSlices = 5;

  /// Meta comum de reserva: 6 meses de custos fixos (a mesma da tela Reserva).
  static const reserveGoalMonths = 6;

  DateTime month = Dates.firstDayOfMonth(Dates.today());
  MonthSummary summary = MonthSummary.empty;
  List<Entry> entries = const [];
  List<CategoryTotal> byCategory = const [];

  /// Custos fixos ativos (assinaturas, contas fixas e parcelas).
  List<Recurrence> fixedCosts = const [];

  /// Custos fixos cujo dia já chegou neste mês, mas sem lançamento (foi excluído no
  /// histórico). Eles aparecem em "Custos fixos" e não entram no "Saiu".
  List<Recurrence> missingFixed = const [];

  /// Saídas do mês anterior ao exibido, para a comparação.
  int previousExpenseCents = 0;

  /// A pessoa usou o app no mês anterior (salário ou lançamento próprio). Um mês só com
  /// parcelas lançadas pelo motor não serve de comparação ("392% mais que em novembro").
  bool previousMonthTracked = false;

  /// Total guardado na reserva de emergência (todos os meses).
  int reserveTotalCents = 0;
  bool loading = true;

  bool get isCurrentMonth => Dates.refMonth(month) == Dates.refMonth(Dates.today());

  /// Soma mensal dos custos fixos ativos.
  int get fixedCostsCents => fixedCosts.fold(0, (sum, r) => sum + r.amountCents);

  /// Salário + outras entradas do mês ("Entrou").
  int get incomeTotalCents => (summary.salaryCents ?? 0) + summary.incomeCents;

  List<Entry> get latest => entries.take(latestCount).toList();

  /// Os últimos lançamentos agrupados por dia ("HOJE", "10 DE DEZ.").
  List<DayGroup> get latestByDay {
    final days = <DateTime>[];
    final byDay = <DateTime, List<Entry>>{};
    for (final e in latest) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      if (!byDay.containsKey(day)) days.add(day);
      byDay.putIfAbsent(day, () => []).add(e);
    }
    return [for (final d in days) DayGroup(d, byDay[d]!)];
  }

  int get expenseTotalCents => byCategory.fold(0, (sum, c) => sum + c.totalCents);

  /// Categorias que aparecem com cor própria em "Para onde foi".
  List<CategoryTotal> get spendTop =>
      byCategory.length <= spendSlices ? byCategory : byCategory.take(spendSlices - 1).toList();

  List<CategoryTotal> get _spendTail => byCategory.skip(spendTop.length).toList();

  /// O resto, somado na fatia "Outras".
  int get spendOtherCents => _spendTail.fold(0, (sum, c) => sum + c.totalCents);
  int get spendOtherCount => _spendTail.length;

  /// Comparação com o mês anterior; nula se um dos dois meses não tem gastos ou se o
  /// anterior não foi acompanhado no app.
  ExpenseComparison? get expenseComparison {
    final prev = previousExpenseCents;
    final cur = summary.expenseCents;
    if (!previousMonthTracked || prev <= 0 || cur <= 0) return null;
    final percent = ((cur - prev).abs() * 100 / prev).round();
    if (percent == 0) return null;
    return ExpenseComparison(percent: percent, less: cur < prev);
  }

  /// A próxima cobrança de custo fixo depois de hoje (a de hoje já foi lançada na abertura).
  NextCharge? get nextCharge {
    final today = Dates.today();
    NextCharge? best;
    for (final r in fixedCosts) {
      var date = Dates.billingDate(today.year, today.month, r.billingDay);
      if (!date.isAfter(today)) {
        date = Dates.billingDate(today.year, today.month + 1, r.billingDay);
      }
      if (date.isBefore(r.startDate)) {
        date = Dates.billingDate(r.startDate.year, r.startDate.month, r.billingDay);
      }
      final end = r.endDate;
      if (end != null && date.isAfter(end)) continue;
      if (best == null || date.isBefore(best.date)) best = NextCharge(r, date);
    }
    return best;
  }

  /// Quantos meses de custos fixos a reserva cobre (ex.: 8,4). Sem custos fixos, nulo.
  double? get reserveMonths {
    final fixed = fixedCostsCents;
    if (fixed <= 0) return null;
    return (reserveTotalCents < 0 ? 0 : reserveTotalCents) / fixed;
  }

  /// Progresso até a meta de 6 meses, de 0 a 1.
  double? get reserveProgress {
    final m = reserveMonths;
    return m == null ? null : (m / reserveGoalMonths).clamp(0, 1).toDouble();
  }

  /// Lança recorrências devidas e recarrega. Chamar na abertura e ao voltar do 2º plano.
  Future<void> refresh() async {
    await _recurrences.materializeDue(Dates.today());
    await load();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final previous = Dates.addMonths(month, -1);
    final results = await Future.wait([
      _entries.summary(month),
      _entries.inMonth(month),
      _entries.expenseByCategory(month),
      _salaries.of(month),
      _recurrences.active(),
      _reserve.movedInMonth(month),
      _entries.summary(previous),
      _reserve.total(),
      _recurrences.launchedIn(Dates.refMonth(month)),
      _entries.hasOwnEntries(previous),
      _salaries.of(previous),
    ]);
    summary = (results[0] as MonthSummary)
        .withSalary(results[3] as int?)
        .withReserve(results[5] as int);
    entries = results[1] as List<Entry>;
    byCategory = results[2] as List<CategoryTotal>;
    fixedCosts = results[4] as List<Recurrence>;
    previousExpenseCents = (results[6] as MonthSummary).expenseCents;
    reserveTotalCents = results[7] as int;
    missingFixed = isCurrentMonth ? _missing(results[8] as Set<int>) : const [];
    previousMonthTracked = results[9] as bool || results[10] != null;
    loading = false;
    notifyListeners();
  }

  /// Custos fixos com cobrança devida neste mês e sem lançamento.
  List<Recurrence> _missing(Set<int> launched) {
    final today = Dates.today();
    final thisMonth = Dates.refMonth(today);
    return [
      for (final r in fixedCosts)
        if (!launched.contains(r.id) &&
            _recurrences.engine.dueOccurrences(r, today).any((o) => o.refMonth == thisMonth))
          r,
    ];
  }

  /// Salário do mês exibido. Substitui o valor anterior; null remove.
  Future<void> setSalary(int? cents) async {
    if (cents == null || cents <= 0) {
      await _salaries.clear(month);
    } else {
      await _salaries.set(month, cents);
    }
    await load();
  }

  /// Escolher o mês pelo seletor ("Dezembro ⌄"). Meses futuros ainda não existem.
  Future<void> setMonth(DateTime m) {
    final first = Dates.firstDayOfMonth(m);
    final current = Dates.firstDayOfMonth(Dates.today());
    month = first.isAfter(current) ? current : first;
    return load();
  }

  Future<void> previousMonth() => setMonth(Dates.addMonths(month, -1));

  Future<void> nextMonth() {
    if (isCurrentMonth) return Future.value();
    return setMonth(Dates.addMonths(month, 1));
  }

  Future<void> delete(int entryId) async {
    // Remove da lista na hora (o Dismissible exige sair da árvore no mesmo frame).
    entries = entries.where((e) => e.id != entryId).toList();
    notifyListeners();
    await _entries.delete(entryId);
    await load();
  }
}
