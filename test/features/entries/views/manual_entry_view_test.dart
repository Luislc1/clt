import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/views/manual_entry_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late TestDependencies deps;

  Future<void> pumpManual(WidgetTester tester) => tester.pumpApp(
    ManualEntryView(draft: EntryDraft.manual(DateTime.now())),
    providers: deps.services(),
  );

  FilledButton bottomButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  Future<void> tapCategory(WidgetTester tester, String name) async {
    await tester.ensureVisible(find.text(name));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  setUp(() => deps = TestDependencies());

  group('ManualEntryView', () {
    testWidgets('formulário vazio diz que falta o valor', (tester) async {
      // Arrange
      await pumpManual(tester);

      // Act
      final button = bottomButton(tester);

      // Assert
      expect(find.text('Lançar digitando'), findsOneWidget);
      expect(find.text('Gastei'), findsOneWidget);
      expect(find.text('Recebi'), findsOneWidget);
      expect(find.text('Falta o valor'), findsOneWidget);
      expect(button.onPressed, isNull);
    });

    testWidgets('com valor, o botão passa a pedir a categoria', (tester) async {
      // Arrange
      await pumpManual(tester);

      // Act
      await tester.enterText(find.byType(TextField).first, '30');
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Falta a categoria'), findsOneWidget);
    });

    testWidgets('com valor e categoria, "Lançar" grava o lançamento', (tester) async {
      // Arrange
      await pumpManual(tester);
      await tester.enterText(find.byType(TextField).first, '30');
      await tester.pumpAndSettle();
      await tapCategory(tester, 'Transporte');

      // Act
      await tester.tap(find.text('Lançar'));
      await tester.pumpAndSettle();

      // Assert
      final entry = deps.entries.entries.single;
      expect(entry.amountCents, 3000);
      expect(entry.place, isNull);
    });

    testWidgets('"Recebi" mostra só as categorias de receita', (tester) async {
      // Arrange
      await pumpManual(tester);

      // Act
      await tester.tap(find.text('Recebi'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Salário'), findsOneWidget);
      expect(find.text('Transporte'), findsNothing);
      expect(find.text('Como pagou'), findsNothing);
    });
  });
}
