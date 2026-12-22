import 'package:clt/controllers/home_controller.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/data/repositories/entry_repository.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/data/repositories/salary_repository.dart';
import 'package:clt/models/entry.dart';
import 'package:clt/models/summary.dart';
import 'package:flutter_test/flutter_test.dart';

class _Entries extends Fake implements EntryRepository {
  @override
  Future<MonthSummary> summary(DateTime month) async =>
      const MonthSummary(incomeCents: 20000, expenseCents: 150000);
  @override
  Future<List<Entry>> inMonth(DateTime month, {int? categoryId, int? limit}) async => const [];
  @override
  Future<List<CategoryTotal>> expenseByCategory(DateTime month) async => const [];
}

class _Recurrences extends Fake implements RecurrenceRepository {}

/// Salário por mês em memória.
class _Salaries extends Fake implements SalaryRepository {
  final byMonth = <String, int>{};

  @override
  Future<int?> of(DateTime date) async => byMonth[Dates.refMonth(date)];
  @override
  Future<void> set(DateTime date, int amountCents) async =>
      byMonth[Dates.refMonth(date)] = amountCents;
  @override
  Future<void> clear(DateTime date) async => byMonth.remove(Dates.refMonth(date));
}

void main() {
  test('saldo = salário + outras entradas − saídas; cada mês tem o seu salário', () async {
    final salaries = _Salaries();
    final home = HomeController(_Entries(), _Recurrences(), salaries);
    await home.load();
    expect(home.summary.salaryCents, isNull); // mês novo: sem salário
    expect(home.summary.balanceCents, 20000 - 150000);

    await home.setSalary(450000);
    expect(home.summary.salaryCents, 450000);
    expect(home.summary.balanceCents, 450000 + 20000 - 150000);

    await home.previousMonth();
    expect(home.summary.salaryCents, isNull); // o salário não passa para outro mês

    await home.nextMonth();
    await home.setSalary(null);
    expect(home.summary.salaryCents, isNull);
  });
}
