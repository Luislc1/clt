import 'package:clt/controllers/home_controller.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/data/repositories/entry_repository.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/data/repositories/reserve_repository.dart';
import 'package:clt/data/repositories/salary_repository.dart';
import 'package:clt/models/entry.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/models/recurrence.dart';
import 'package:clt/models/summary.dart';
import 'package:flutter_test/flutter_test.dart';

class _Entries extends Fake implements EntryRepository {
  @override
  Future<MonthSummary> summary(DateTime month) async =>
      const MonthSummary(incomeCents: 20000, expenseCents: 150000);
  @override
  Future<List<Entry>> inMonth(DateTime month, {int? categoryId, int? limit}) async => const [];
  @override
  Future<List<CategoryTotal>> expenseByCategory(DateTime month) async => [
    for (final (i, cents) in _cats.indexed)
      CategoryTotal(
        categoryId: i + 1,
        slug: 'cat${i + 1}',
        name: 'Cat ${i + 1}',
        icon: 'label',
        totalCents: cents,
      ),
  ];
}

var _cats = [50000, 30000, 20000, 15000, 10000, 5000, 2000, 1500, 1000, 500];

class _Recurrences extends Fake implements RecurrenceRepository {
  @override
  Future<List<Recurrence>> active() async => [
    Recurrence(
      kind: RecurrenceKind.subscription,
      description: 'Netflix',
      amountCents: 5590,
      categoryId: 1,
      channel: Channel.online,
      billingDay: 12,
      startDate: DateTime(2026, 1, 12),
    ),
    Recurrence(
      kind: RecurrenceKind.fixedBill,
      description: 'Aluguel',
      amountCents: 120000,
      categoryId: 2,
      channel: Channel.inPerson,
      billingDay: 10,
      startDate: DateTime(2026, 1, 10),
    ),
  ];
}

class _Reserve extends Fake implements ReserveRepository {
  int moved = 0;
  @override
  Future<int> movedInMonth(DateTime month) async => moved;
}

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
    final reserve = _Reserve();
    final home = HomeController(_Entries(), _Recurrences(), salaries, reserve);
    await home.load();
    expect(home.summary.salaryCents, isNull); // mês novo: sem salário
    expect(home.summary.balanceCents, 20000 - 150000);
    expect(home.fixedCostsCents, 5590 + 120000); // pílula "Custos fixos"

    await home.setSalary(450000);
    expect(home.summary.salaryCents, 450000);
    expect(home.summary.balanceCents, 450000 + 20000 - 150000);

    reserve.moved = 50000; // guardou 500 na reserva este mês
    await home.load();
    expect(home.summary.reserveCents, 50000);
    expect(home.summary.balanceCents, 450000 + 20000 - 150000 - 50000);
    reserve.moved = 0;

    await home.previousMonth();
    expect(home.summary.salaryCents, isNull); // o salário não passa para outro mês

    await home.nextMonth();
    await home.setSalary(null);
    expect(home.summary.salaryCents, isNull);
  });

  test('gráfico: 7 maiores categorias e o resto somado em "Outras"', () async {
    final home = HomeController(_Entries(), _Recurrences(), _Salaries(), _Reserve());
    await home.load();
    expect(home.topCategories, hasLength(7));
    expect(home.topCategories.first.name, 'Cat 1');
    expect(home.otherCategoriesCount, 3);
    expect(home.otherCategoriesCents, 3000);
    expect(home.expenseTotalCents, 135000);
  });

  test('gráfico: com 8 categorias, todas aparecem (sem "Outras" de uma só)', () async {
    _cats = [50000, 30000, 20000, 15000, 10000, 5000, 2000, 1500];
    addTearDown(() => _cats = [50000, 30000, 20000, 15000, 10000, 5000, 2000, 1500, 1000, 500]);
    final home = HomeController(_Entries(), _Recurrences(), _Salaries(), _Reserve());
    await home.load();
    expect(home.topCategories, hasLength(8));
    expect(home.otherCategoriesCount, 0);
  });
}
