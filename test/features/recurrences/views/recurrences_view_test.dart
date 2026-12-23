import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/views/recurrences_view.dart';
import 'package:clt/features/recurrences/views/widgets/recurrence_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_data.dart';
import '../../../support/test_dependencies.dart';

void main() {
  final today = Dates.today();
  final monthName = Dates.monthName(today);

  late TestDependencies deps;

  Future<void> pumpFixedCosts(WidgetTester tester) => tester.pumpApp(
    const RecurrencesView(),
    providers: deps.providers(),
    size: const Size(400, 1800),
  );

  Future<void> openActions(WidgetTester tester, String description) async {
    await tester.tap(find.widgetWithText(RecurrenceTile, description));
    await tester.pumpAndSettle();
  }

  setUp(() {
    deps = TestDependencies();
    deps.recurrences.recurrences.addAll([
      TestData.recurrence(
        id: 1,
        kind: RecurrenceKind.fixedBill,
        description: 'Aluguel',
        amountCents: 150000,
        billingDay: 1,
        startDate: DateTime(2026),
      ),
      TestData.recurrence(id: 2, description: 'Netflix', billingDay: 1, startDate: DateTime(2026)),
    ]);
    deps.recurrences.markLaunched(2, today);
  });

  group('RecurrencesView', () {
    testWidgets('separa os custos por tipo', (tester) async {
      // Arrange
      final expected = ['Contas fixas', 'Assinaturas'];

      // Act
      await pumpFixedCosts(tester);

      // Assert
      for (final section in expected) {
        expect(find.text(section.toUpperCase()), findsOneWidget);
      }
      expect(find.byType(RecurrenceTile), findsNWidgets(2));
    });

    testWidgets('marca o custo vencido sem lançamento como não lançado', (tester) async {
      // Arrange
      deps.recurrences.launched.clear();
      deps.recurrences.markLaunched(2, today);

      // Act
      await pumpFixedCosts(tester);

      // Assert
      expect(
        find.descendant(
          of: find.widgetWithText(RecurrenceTile, 'Aluguel'),
          matching: find.text('Não lançado'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sem custos fixos mostra o aviso', (tester) async {
      // Arrange
      deps.recurrences.recurrences.clear();

      // Act
      await pumpFixedCosts(tester);

      // Assert
      expect(find.text('Nenhum custo fixo ainda.'), findsOneWidget);
    });

    testWidgets('"Lançar no mês" lança o custo e avisa', (tester) async {
      // Arrange
      await pumpFixedCosts(tester);
      await openActions(tester, 'Aluguel');

      // Act
      await tester.tap(find.text('Lançar em $monthName'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Aluguel lançado em $monthName'), findsOneWidget);
      expect(deps.recurrences.launched[Dates.refMonth(today)], contains(1));
    });

    testWidgets('cancelar pede confirmação e tira o custo da lista', (tester) async {
      // Arrange
      await pumpFixedCosts(tester);
      await openActions(tester, 'Netflix');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Sim, cancelar'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.widgetWithText(RecurrenceTile, 'Netflix'), findsNothing);
      expect(deps.recurrences.byId(2).endDate, isNotNull);
    });
  });
}
