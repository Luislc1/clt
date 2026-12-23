import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/salary/data/salary_repository.dart';

class FakeSalaryRepository implements SalaryRepository {
  final byMonth = <String, int>{};

  @override
  Future<int?> of(DateTime date) async => byMonth[Dates.refMonth(date)];

  @override
  Future<void> set(DateTime date, int amountCents) async =>
      byMonth[Dates.refMonth(date)] = amountCents;

  @override
  Future<void> clear(DateTime date) async => byMonth.remove(Dates.refMonth(date));
}
