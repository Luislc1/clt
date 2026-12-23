import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/views/manual_entry_view.dart';
import 'package:clt/features/entries/views/widgets/entry_tile.dart';
import 'package:clt/features/history/views/history_view.dart';
import 'package:clt/features/history/views/widgets/history_filter_chip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_data.dart';
import '../../../support/test_dependencies.dart';

void main() {
  final month = DateTime(2026, 12);

  late TestDependencies deps;

  Future<void> pumpHistory(WidgetTester tester, {int? categoryId}) => tester.pumpApp(
    HistoryView(month: month, categoryId: categoryId),
    providers: deps.services(),
  );

  setUp(() {
    deps = TestDependencies();
    for (final entry in [
      TestData.entry(
        description: 'Uber',
        amountCents: 2500,
        date: DateTime(2026, 12, 3),
        category: TestData.transport,
      ),
      TestData.entry(description: 'Feira', amountCents: 8000, date: DateTime(2026, 12, 5)),
      TestData.entry(
        type: EntryType.income,
        description: 'Freela',
        amountCents: 50000,
        date: DateTime(2026, 12, 10),
        category: TestData.otherIncome,
      ),
    ]) {
      deps.entries.insert(entry);
    }
  });

  group('HistoryView', () {
    testWidgets('mostra o mês com o total de lançamentos', (tester) async {
      // Arrange
      final title = 'Lançamentos de ${Dates.monthName(month)}';

      // Act
      await pumpHistory(tester);

      // Assert
      expect(find.text(title), findsOneWidget);
      expect(find.text('3 lançamentos'), findsOneWidget);
      expect(find.byType(EntryTile), findsNWidgets(3));
    });

    testWidgets('o filtro de categoria mostra só os lançamentos dela', (tester) async {
      // Arrange
      await pumpHistory(tester);

      final chip = find.descendant(
        of: find.byType(HistoryFilterChip),
        matching: find.text('Mercado'),
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(chip);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('1 lançamento'), findsOneWidget);
      expect(find.text('Feira'), findsOneWidget);
      expect(find.text('Uber'), findsNothing);
    });

    testWidgets('abre já filtrado pela categoria pedida', (tester) async {
      // Arrange
      final categoryId = TestData.market.id;

      // Act
      await pumpHistory(tester, categoryId: categoryId);

      // Assert
      expect(find.text('1 lançamento'), findsOneWidget);
      expect(find.text('Feira'), findsOneWidget);
    });

    testWidgets('mês sem lançamentos mostra o aviso', (tester) async {
      // Arrange
      deps.entries.entries.clear();

      // Act
      await pumpHistory(tester);

      // Assert
      expect(find.text('Nenhum lançamento neste mês.'), findsOneWidget);
    });

    testWidgets('arrastar e confirmar exclui o lançamento', (tester) async {
      // Arrange
      await pumpHistory(tester);

      // Act
      await tester.drag(find.text('Uber'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Uber'), findsNothing);
      expect(deps.entries.entries.map((e) => e.description), isNot(contains('Uber')));
    });

    testWidgets('tocar no lançamento abre a edição', (tester) async {
      // Arrange
      await pumpHistory(tester);

      // Act
      await tester.tap(find.text('Feira'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ManualEntryView), findsOneWidget);
    });
  });
}
