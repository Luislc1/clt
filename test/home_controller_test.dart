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
import 'package:clt/services/recurrence_engine.dart';
import 'package:flutter_test/flutter_test.dart';

class _Entries extends Fake implements EntryRepository {
  /// Saídas do mês anterior ao de hoje (para "Você gastou 25% menos que em novembro").
  int previousExpense = 150000;

  /// O mês anterior tem lançamento feito pela pessoa (não só do motor de recorrência).
  bool previousOwnEntries = true;

  @override
  Future<bool> hasOwnEntries(DateTime month) async => previousOwnEntries;

  @override
  Future<MonthSummary> summary(DateTime month) async => MonthSummary(
    incomeCents: 20000,
    expenseCents: Dates.refMonth(month) == Dates.refMonth(Dates.today()) ? 150000 : previousExpense,
  );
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
  int netflixDay = 12;

  /// Ids com lançamento no mês; o Aluguel (id 2) começa com o mês excluído.
  Set<int> launched = {1};

  @override
  RecurrenceEngine get engine => const RecurrenceEngine();
  @override
  Future<Set<int>> launchedIn(String refMonth) async => launched;

  @override
  Future<List<Recurrence>> active() async => [
    Recurrence(
      id: 1,
      kind: RecurrenceKind.subscription,
      description: 'Netflix',
      amountCents: 5590,
      categoryId: 1,
      channel: Channel.online,
      billingDay: netflixDay,
      startDate: DateTime(2026, 1, 12),
    ),
    Recurrence(
      id: 2,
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
  int totalCents = 0;
  @override
  Future<int> movedInMonth(DateTime month) async => moved;
  @override
  Future<int> total() async => totalCents;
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

  test('"Para onde foi": 4 categorias com cor e o resto em "Outras"', () async {
    final home = HomeController(_Entries(), _Recurrences(), _Salaries(), _Reserve());
    await home.load();
    expect(home.spendTop, hasLength(4));
    expect(home.spendTop.first.name, 'Cat 1');
    expect(home.spendOtherCount, 6);
    expect(home.spendOtherCents, 10000 + 5000 + 2000 + 1500 + 1000 + 500);
    expect(home.expenseTotalCents, 135000);
  });

  test('"Para onde foi": com até 5 categorias, todas aparecem (sem "Outras")', () async {
    _cats = [50000, 30000, 20000, 15000, 10000];
    addTearDown(() => _cats = [50000, 30000, 20000, 15000, 10000, 5000, 2000, 1500, 1000, 500]);
    final home = HomeController(_Entries(), _Recurrences(), _Salaries(), _Reserve());
    await home.load();
    expect(home.spendTop, hasLength(5));
    expect(home.spendOtherCount, 0);
    expect(home.spendOtherCents, 0);
  });

  test('comparação com o mês anterior: menos, mais ou nada', () async {
    final entries = _Entries()..previousExpense = 200000;
    final home = HomeController(entries, _Recurrences(), _Salaries(), _Reserve());
    await home.load();
    expect(home.expenseComparison?.percent, 25);
    expect(home.expenseComparison?.less, isTrue);

    entries.previousExpense = 100000;
    await home.load();
    expect(home.expenseComparison?.percent, 50);
    expect(home.expenseComparison?.less, isFalse);

    entries.previousExpense = 0; // mês anterior sem gastos: sem comparação
    await home.load();
    expect(home.expenseComparison, isNull);
  });

  test('sem comparação quando o mês anterior só tem parcelas lançadas pelo app', () async {
    final entries = _Entries()
      ..previousExpense = 18325
      ..previousOwnEntries = false;
    final salaries = _Salaries();
    final home = HomeController(entries, _Recurrences(), salaries, _Reserve());
    await home.load();
    expect(home.expenseComparison, isNull); // nada de "392% mais que em novembro"

    // Com o salário de novembro informado, novembro conta como acompanhado.
    await salaries.set(Dates.addMonths(Dates.today(), -1), 300000);
    await home.load();
    expect(home.expenseComparison, isNotNull);
  });

  test('próxima cobrança: a de hoje já entrou, vale a seguinte', () async {
    final today = Dates.today();
    final recurrences = _Recurrences()..netflixDay = today.day;
    final home = HomeController(_Entries(), recurrences, _Salaries(), _Reserve());
    await home.load();
    DateTime next(int day) {
      final d = Dates.billingDate(today.year, today.month, day);
      return d.isAfter(today) ? d : Dates.billingDate(today.year, today.month + 1, day);
    }

    final netflix = next(today.day);
    final aluguel = next(10);
    expect(home.nextCharge!.date.isAfter(today), isTrue);
    expect(home.nextCharge!.date, aluguel.isBefore(netflix) ? aluguel : netflix);
  });

  test('custo fixo com o mês excluído aparece como não lançado', () async {
    final today = Dates.today();
    // Os dois já cobraram neste mês (dia 1); só a Netflix tem lançamento.
    final recurrences = _Recurrences()..netflixDay = 1;
    final home = HomeController(_Entries(), recurrences, _Salaries(), _Reserve());
    await home.load();
    final aluguelDue = today.day >= 10;
    expect(home.missingFixed.map((r) => r.description), aluguelDue ? ['Aluguel'] : isEmpty);

    recurrences.launched = {1, 2}; // "Lançar em dezembro"
    await home.load();
    expect(home.missingFixed, isEmpty);

    // Em outro mês não há aviso: o lançamento de novo só vale para o mês atual.
    recurrences.launched = {1};
    await home.previousMonth();
    expect(home.missingFixed, isEmpty);
  });

  test('reserva: meses de custos fixos cobertos e progresso até 6 meses', () async {
    final reserve = _Reserve()..totalCents = (5590 + 120000) * 3;
    final home = HomeController(_Entries(), _Recurrences(), _Salaries(), reserve);
    await home.load();
    expect(home.reserveTotalCents, (5590 + 120000) * 3);
    expect(home.reserveMonths, closeTo(3, 0.001));
    expect(home.reserveProgress, closeTo(0.5, 0.001));

    reserve.totalCents = (5590 + 120000) * 9; // passou da meta: barra cheia
    await home.load();
    expect(home.reserveProgress, 1);
  });
}
