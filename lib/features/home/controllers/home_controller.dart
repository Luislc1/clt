import 'package:flutter/foundation.dart';

import 'package:clt/core/events/data_changes.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/models/day_group.dart';
import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/home/data/month_report_repository.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/models/expense_comparison.dart';
import 'package:clt/features/home/models/month_summary.dart';
import 'package:clt/features/home/models/next_charge.dart';
import 'package:clt/features/home/models/spend_breakdown.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/services/recurrence_engine.dart';
import 'package:clt/features/salary/data/salary_repository.dart';

class HomeController extends ChangeNotifier {
  HomeController({
    required this._entries,
    required this._reports,
    required this._recurrences,
    required this._salaries,
    required this._reserve,
    required this._changes,
    this._engine = const RecurrenceEngine(),
  }) {
    _changes.addListener(refresh);
  }

  final EntryRepository _entries;
  final MonthReportRepository _reports;
  final RecurrenceRepository _recurrences;
  final SalaryRepository _salaries;
  final ReserveReader _reserve;
  final DataChangeSource _changes;
  final RecurrenceEngine _engine;

  static const latestCount = 8;
  static const spendSlices = 5;
  static const reserveGoalMonths = 6;

  DateTime month = Dates.firstDayOfMonth(Dates.today());
  MonthSummary summary = MonthSummary.empty;
  List<Entry> entries = const [];
  List<CategoryTotal> byCategory = const [];
  List<Recurrence> fixedCosts = const [];
  List<Recurrence> missingFixed = const [];
  int previousExpenseCents = 0;
  bool previousMonthTracked = false;
  int reserveTotalCents = 0;
  bool loading = true;

  bool get isCurrentMonth => Dates.refMonth(month) == Dates.refMonth(Dates.today());

  int get fixedCostsCents => fixedCosts.fold(0, (sum, r) => sum + r.amountCents);

  int get incomeTotalCents => (summary.salaryCents ?? 0) + summary.incomeCents;

  List<Entry> get latest => entries.take(latestCount).toList();

  List<DayGroup> get latestByDay => DayGroup.group(latest);

  SpendBreakdown get _spend => SpendBreakdown(byCategory, slices: spendSlices);

  int get expenseTotalCents => _spend.totalCents;

  List<CategoryTotal> get spendTop => _spend.top;

  int get spendOtherCents => _spend.otherCents;

  int get spendOtherCount => _spend.otherCount;

  ExpenseComparison? get expenseComparison => ExpenseComparison.between(
    previousCents: previousExpenseCents,
    currentCents: summary.expenseCents,
    previousTracked: previousMonthTracked,
  );

  NextCharge? get nextCharge {
    final today = Dates.today();
    NextCharge? best;
    for (final recurrence in fixedCosts) {
      final date = _nextChargeDate(recurrence, today);
      final end = recurrence.endDate;
      if (end != null && date.isAfter(end)) continue;
      if (best == null || date.isBefore(best.date)) best = NextCharge(recurrence, date);
    }
    return best;
  }

  double? get reserveMonths {
    final fixed = fixedCostsCents;
    if (fixed <= 0) return null;
    return (reserveTotalCents < 0 ? 0 : reserveTotalCents) / fixed;
  }

  double? get reserveProgress {
    final months = reserveMonths;
    return months == null ? null : (months / reserveGoalMonths).clamp(0, 1).toDouble();
  }

  Future<void> refresh() async {
    await _recurrences.materializeDue(Dates.today());
    await load();
  }

  Future<void> load() async {
    loading = true;
    notifyListeners();
    final previous = Dates.addMonths(month, -1);
    final results = await Future.wait([
      _reports.summary(month),
      _entries.inMonth(month),
      _reports.expenseByCategory(month),
      _salaries.of(month),
      _recurrences.active(),
      _reserve.movedInMonth(month),
      _reports.summary(previous),
      _reserve.total(),
      _recurrences.launchedIn(Dates.refMonth(month)),
      _reports.hasOwnEntries(previous),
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

  Future<void> setSalary(int? cents) async {
    if (cents == null || cents <= 0) {
      await _salaries.clear(month);
    } else {
      await _salaries.set(month, cents);
    }
    await load();
  }

  Future<void> setMonth(DateTime value) {
    final first = Dates.firstDayOfMonth(value);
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
    entries = entries.where((e) => e.id != entryId).toList();
    notifyListeners();
    await _entries.delete(entryId);
    await load();
  }

  @override
  void dispose() {
    _changes.removeListener(refresh);
    super.dispose();
  }

  DateTime _nextChargeDate(Recurrence recurrence, DateTime today) {
    var date = Dates.billingDate(today.year, today.month, recurrence.billingDay);
    if (!date.isAfter(today)) {
      date = Dates.billingDate(today.year, today.month + 1, recurrence.billingDay);
    }
    final start = recurrence.startDate;
    if (date.isBefore(start)) {
      date = Dates.billingDate(start.year, start.month, recurrence.billingDay);
    }
    return date;
  }

  List<Recurrence> _missing(Set<int> launched) {
    final today = Dates.today();
    final thisMonth = Dates.refMonth(today);
    return [
      for (final recurrence in fixedCosts)
        if (!launched.contains(recurrence.id) &&
            _engine.dueOccurrences(recurrence, today).any((o) => o.refMonth == thisMonth))
          recurrence,
    ];
  }
}
