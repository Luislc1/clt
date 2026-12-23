import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/home/data/month_report_repository.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/models/month_summary.dart';

class FakeMonthReportRepository implements MonthReportRepository {
  final summaries = <String, MonthSummary>{};
  final ownEntries = <String, bool>{};
  List<CategoryTotal> categoryTotals = const [];

  void setSummary(DateTime month, {int incomeCents = 0, int expenseCents = 0}) =>
      summaries[Dates.refMonth(month)] = MonthSummary(
        incomeCents: incomeCents,
        expenseCents: expenseCents,
      );

  @override
  Future<MonthSummary> summary(DateTime month) async =>
      summaries[Dates.refMonth(month)] ?? MonthSummary.empty;

  @override
  Future<List<CategoryTotal>> expenseByCategory(DateTime month) async => categoryTotals;

  @override
  Future<bool> hasOwnEntries(DateTime month) async =>
      ownEntries[Dates.refMonth(month)] ?? summaries.containsKey(Dates.refMonth(month));
}
