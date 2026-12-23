import 'package:clt/core/events/data_changes.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_entry_repository.dart';
import '../../../support/fakes/fake_month_report_repository.dart';
import '../../../support/fakes/fake_recurrence_repository.dart';
import '../../../support/fakes/fake_reserve_repository.dart';
import '../../../support/fakes/fake_salary_repository.dart';
import '../../../support/test_data.dart';

void main() {
  final today = Dates.today();
  final thisMonth = Dates.firstDayOfMonth(today);
  final lastMonth = Dates.addMonths(thisMonth, -1);

  late FakeEntryRepository entries;
  late FakeMonthReportRepository reports;
  late FakeRecurrenceRepository recurrences;
  late FakeSalaryRepository salaries;
  late FakeReserveRepository reserve;
  late DataChanges changes;
  late HomeController home;

  setUp(() {
    entries = FakeEntryRepository();
    reports = FakeMonthReportRepository()
      ..setSummary(thisMonth, incomeCents: 20000, expenseCents: 150000);
    recurrences = FakeRecurrenceRepository();
    salaries = FakeSalaryRepository();
    reserve = FakeReserveRepository();
    changes = DataChanges();
    home = HomeController(
      entries: entries,
      reports: reports,
      recurrences: recurrences,
      salaries: salaries,
      reserve: reserve,
      changes: changes,
    );
    addTearDown(home.dispose);
  });

  group('HomeController saldo', () {
    test('sem salário, o saldo é entradas menos saídas', () async {
      // Arrange
      await salaries.clear(thisMonth);

      // Act
      await home.load();

      // Assert
      expect(home.summary.salaryCents, isNull);
      expect(home.summary.balanceCents, 20000 - 150000);
    });

    test('definir o salário entra no saldo do mês', () async {
      // Arrange
      await home.load();

      // Act
      await home.setSalary(450000);

      // Assert
      expect(home.summary.salaryCents, 450000);
      expect(home.summary.balanceCents, 450000 + 20000 - 150000);
    });

    test('o que foi guardado na reserva sai do saldo', () async {
      // Arrange
      await salaries.set(thisMonth, 450000);
      await reserve.deposit(50000, today);

      // Act
      await home.load();

      // Assert
      expect(home.summary.reserveCents, 50000);
      expect(home.summary.balanceCents, 450000 + 20000 - 150000 - 50000);
    });

    test('cada mês tem o seu salário', () async {
      // Arrange
      await salaries.set(thisMonth, 450000);
      await home.load();

      // Act
      await home.previousMonth();

      // Assert
      expect(home.summary.salaryCents, isNull);
    });

    test('salário vazio apaga o salário do mês', () async {
      // Arrange
      await salaries.set(thisMonth, 450000);
      await home.load();

      // Act
      await home.setSalary(null);

      // Assert
      expect(home.summary.salaryCents, isNull);
      expect(salaries.byMonth, isEmpty);
    });
  });

  group('HomeController navegação entre meses', () {
    test('não avança além do mês atual', () async {
      // Arrange
      await home.load();

      // Act
      await home.nextMonth();

      // Assert
      expect(home.month, thisMonth);
      expect(home.isCurrentMonth, isTrue);
    });
  });

  group('HomeController "Para onde foi"', () {
    test('mostra as fatias e o total de gastos por categoria', () async {
      // Arrange
      reports.categoryTotals = [
        for (final (index, cents) in [50000, 30000, 20000, 15000, 10000, 5000].indexed)
          CategoryTotal(
            categoryId: index + 1,
            slug: 'cat$index',
            name: 'Cat $index',
            icon: 'label',
            totalCents: cents,
          ),
      ];

      // Act
      await home.load();

      // Assert
      expect(home.spendTop, hasLength(4));
      expect(home.spendOtherCount, 2);
      expect(home.spendOtherCents, 15000);
      expect(home.expenseTotalCents, 130000);
    });
  });

  group('HomeController comparação com o mês anterior', () {
    test('compara quando o mês anterior foi acompanhado', () async {
      // Arrange
      reports.setSummary(lastMonth, expenseCents: 200000);

      // Act
      await home.load();

      // Assert
      expect(home.expenseComparison?.percent, 25);
      expect(home.expenseComparison?.less, isTrue);
    });

    test('não compara quando o mês anterior só tem lançamentos automáticos', () async {
      // Arrange
      reports.setSummary(lastMonth, expenseCents: 18325);
      reports.ownEntries[Dates.refMonth(lastMonth)] = false;

      // Act
      await home.load();

      // Assert
      expect(home.expenseComparison, isNull);
    });

    test('compara quando o mês anterior tem salário definido', () async {
      // Arrange
      reports.setSummary(lastMonth, expenseCents: 18325);
      reports.ownEntries[Dates.refMonth(lastMonth)] = false;
      await salaries.set(lastMonth, 300000);

      // Act
      await home.load();

      // Assert
      expect(home.expenseComparison, isNotNull);
    });
  });

  group('HomeController custos fixos', () {
    test('soma os custos fixos ativos', () async {
      // Arrange
      recurrences.recurrences.addAll([
        TestData.recurrence(id: 1, amountCents: 5590),
        TestData.recurrence(id: 2, kind: RecurrenceKind.fixedBill, amountCents: 120000),
      ]);

      // Act
      await home.load();

      // Assert
      expect(home.fixedCostsCents, 5590 + 120000);
    });

    test('a cobrança de hoje já entrou: a próxima é a do mês seguinte', () async {
      // Arrange
      recurrences.recurrences.add(
        TestData.recurrence(billingDay: today.day, startDate: DateTime(today.year - 1)),
      );

      // Act
      await home.load();

      // Assert
      expect(home.nextCharge!.date, Dates.billingDate(today.year, today.month + 1, today.day));
      expect(home.nextCharge!.date.isAfter(today), isTrue);
    });

    test('custo fixo vencido sem lançamento no mês aparece como não lançado', () async {
      // Arrange
      recurrences.recurrences.add(
        TestData.recurrence(description: 'Aluguel', billingDay: 1, startDate: DateTime(2026)),
      );

      // Act
      await home.load();

      // Assert
      expect(home.missingFixed.map((r) => r.description), ['Aluguel']);
    });

    test('custo fixo já lançado no mês não aparece como pendente', () async {
      // Arrange
      recurrences.recurrences.add(
        TestData.recurrence(id: 7, billingDay: 1, startDate: DateTime(2026)),
      );
      recurrences.markLaunched(7, thisMonth);

      // Act
      await home.load();

      // Assert
      expect(home.missingFixed, isEmpty);
    });

    test('meses anteriores não mostram pendências', () async {
      // Arrange
      recurrences.recurrences.add(TestData.recurrence(billingDay: 1, startDate: DateTime(2026)));
      await home.load();

      // Act
      await home.previousMonth();

      // Assert
      expect(home.missingFixed, isEmpty);
    });
  });

  group('HomeController reserva', () {
    test('mostra quantos meses de custos fixos a reserva cobre', () async {
      // Arrange
      recurrences.recurrences.add(TestData.recurrence(amountCents: 100000));
      await reserve.setTotal(300000, today);

      // Act
      await home.load();

      // Assert
      expect(home.reserveTotalCents, 300000);
      expect(home.reserveMonths, closeTo(3, 0.001));
      expect(home.reserveProgress, closeTo(0.5, 0.001));
    });

    test('o progresso para em 100% depois de seis meses', () async {
      // Arrange
      recurrences.recurrences.add(TestData.recurrence(amountCents: 100000));
      await reserve.setTotal(900000, today);

      // Act
      await home.load();

      // Assert
      expect(home.reserveProgress, 1);
    });
  });

  group('HomeController atualização', () {
    test('refresh lança os custos fixos vencidos antes de carregar', () async {
      // Arrange
      final before = recurrences.materializedOn.length;

      // Act
      await home.refresh();

      // Assert
      expect(recurrences.materializedOn.length, before + 1);
      expect(home.loading, isFalse);
    });

    test('qualquer mudança de dados recarrega a tela inicial', () async {
      // Arrange
      await home.load();
      await entries.insert(TestData.entry(description: 'Café', date: today));

      // Act
      changes.dataChanged();
      await pumpEventQueue();

      // Assert
      expect(home.entries.map((e) => e.description), ['Café']);
    });

    test('excluir um lançamento tira ele da lista', () async {
      // Arrange
      final id = await entries.insert(TestData.entry(description: 'Café', date: today));
      await home.load();

      // Act
      await home.delete(id);

      // Assert
      expect(home.entries, isEmpty);
      expect(entries.entries, isEmpty);
    });
  });
}
