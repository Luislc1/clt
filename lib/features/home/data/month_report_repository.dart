import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/models/month_summary.dart';

abstract interface class MonthReportRepository {
  Future<MonthSummary> summary(DateTime month);

  Future<List<CategoryTotal>> expenseByCategory(DateTime month);

  Future<bool> hasOwnEntries(DateTime month);
}
