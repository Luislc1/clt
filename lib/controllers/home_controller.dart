import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/entry_repository.dart';
import '../data/repositories/recurrence_repository.dart';
import '../data/repositories/reserve_repository.dart';
import '../data/repositories/salary_repository.dart';
import '../models/entry.dart';
import '../models/recurrence.dart';
import '../models/summary.dart';

/// Tela inicial: saldo do mês, últimos lançamentos e resumo por categoria (RF-08, RF-10).
class HomeController extends ChangeNotifier {
  HomeController(this._entries, this._recurrences, this._salaries, this._reserve);

  final EntryRepository _entries;
  final RecurrenceRepository _recurrences;
  final SalaryRepository _salaries;
  final ReserveRepository _reserve;

  /// Quantos lançamentos a tela inicial mostra antes do "Ver todos".
  static const latestCount = 8;

  DateTime month = Dates.firstDayOfMonth(Dates.today());
  MonthSummary summary = MonthSummary.empty;
  List<Entry> entries = const [];
  List<CategoryTotal> byCategory = const [];

  /// Soma mensal dos custos fixos ativos (assinaturas, contas fixas e parcelas).
  int fixedCostsCents = 0;
  bool loading = true;

  bool get isCurrentMonth => Dates.refMonth(month) == Dates.refMonth(Dates.today());

  List<Entry> get latest => entries.take(latestCount).toList();

  int get expenseTotalCents => byCategory.fold(0, (sum, c) => sum + c.totalCents);

  /// Barras do gráfico da tela inicial. Até 8 categorias, todas aparecem; com mais,
  /// as 7 maiores e o resto somado em "Outras" (a 8ª barra).
  static const chartBars = 8;

  List<CategoryTotal> get topCategories =>
      byCategory.length <= chartBars ? byCategory : byCategory.take(chartBars - 1).toList();

  List<CategoryTotal> get _tail => byCategory.skip(topCategories.length).toList();

  int get otherCategoriesCents => _tail.fold(0, (sum, c) => sum + c.totalCents);

  int get otherCategoriesCount => _tail.length;

  /// Lança recorrências devidas e recarrega. Chamar na abertura e ao voltar do 2º plano.
  Future<void> refresh() async {
    await _recurrences.materializeDue(Dates.today());
    await load();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final results = await Future.wait([
      _entries.summary(month),
      _entries.inMonth(month),
      _entries.expenseByCategory(month),
      _salaries.of(month),
      _recurrences.active(),
      _reserve.movedInMonth(month),
    ]);
    summary = (results[0] as MonthSummary)
        .withSalary(results[3] as int?)
        .withReserve(results[5] as int);
    entries = results[1] as List<Entry>;
    byCategory = results[2] as List<CategoryTotal>;
    fixedCostsCents = (results[4] as List<Recurrence>).fold(0, (sum, r) => sum + r.amountCents);
    loading = false;
    notifyListeners();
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

  Future<void> previousMonth() {
    month = Dates.addMonths(month, -1);
    return load();
  }

  Future<void> nextMonth() {
    if (isCurrentMonth) return Future.value();
    month = Dates.addMonths(month, 1);
    return load();
  }

  Future<void> delete(int entryId) async {
    // Remove da lista na hora (o Dismissible exige sair da árvore no mesmo frame).
    entries = entries.where((e) => e.id != entryId).toList();
    notifyListeners();
    await _entries.delete(entryId);
    await load();
  }
}
