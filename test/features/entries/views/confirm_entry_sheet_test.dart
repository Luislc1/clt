import 'package:clt/core/utils/money.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/views/confirm_entry_sheet.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_data.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late TestDependencies deps;
  late int saved;
  late int recordAgain;

  Future<void> pumpSheet(WidgetTester tester, EntryDraft draft) async {
    saved = 0;
    recordAgain = 0;
    await tester.pumpApp(
      Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            child: ConfirmEntrySheet(
              draft: draft,
              onSaved: () => saved++,
              onClose: () {},
              onRecordAgain: () => recordAgain++,
            ),
          ),
        ),
      ),
      providers: deps.services(),
    );
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);

  setUp(() => deps = TestDependencies());

  group('ConfirmEntrySheet lançamento por voz', () {
    final fullDraft = EntryDraft(
      amountCents: 4500,
      description: 'Combustível',
      place: 'Posto',
      categorySlug: 'transporte',
      source: EntrySource.voice,
      transcript: 'Gastei 45 no posto hoje',
    );

    testWidgets('mostra o que a IA entendeu, sem campos de texto abertos', (tester) async {
      // Arrange
      final draft = fullDraft;

      // Act
      await pumpSheet(tester, draft);

      // Assert
      expect(find.text('Entendi assim'), findsOneWidget);
      expect(find.text('Tudo preenchido'), findsOneWidget);
      expect(find.text(Money.format(4500)), findsOneWidget);
      expect(find.text('Combustível'), findsOneWidget);
      expect(find.text('Posto'), findsOneWidget);
      expect(find.text('Transporte'), findsOneWidget);
      expect(find.text('À vista'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('"Falar de novo" pede uma nova gravação', (tester) async {
      // Arrange
      await pumpSheet(tester, fullDraft);

      // Act
      await tester.tap(find.text('Falar de novo'));

      // Assert
      expect(recordAgain, 1);
    });

    testWidgets('confirmar grava o lançamento com um toque', (tester) async {
      // Arrange
      await pumpSheet(tester, fullDraft);

      // Act
      await tester.tap(button('Confirmar'));
      await tester.pumpAndSettle();

      // Assert
      final entry = deps.entries.entries.single;
      expect(saved, 1);
      expect(entry.amountCents, 4500);
      expect(entry.description, 'Combustível');
      expect(entry.place, 'Posto');
    });

    testWidgets('sem produto nem lugar ainda dá para confirmar', (tester) async {
      // Arrange
      final draft = EntryDraft(
        amountCents: 4500,
        categorySlug: 'transporte',
        source: EntrySource.voice,
      );

      // Act
      await pumpSheet(tester, draft);

      // Assert
      expect(find.text('Opcional'), findsNWidgets(2));
      expect(tester.widget<FilledButton>(button('Confirmar')).onPressed, isNotNull);
    });

    testWidgets('sem categoria, o botão diz o que falta e fica bloqueado', (tester) async {
      // Arrange
      final draft = EntryDraft(amountCents: 4500, source: EntrySource.voice);

      // Act
      await pumpSheet(tester, draft);

      // Assert
      expect(find.text('Falta a categoria'), findsNWidgets(2));
      expect(tester.widget<FilledButton>(button('Falta a categoria')).onPressed, isNull);
    });

    testWidgets('tocar no valor permite corrigir', (tester) async {
      // Arrange
      await pumpSheet(
        tester,
        EntryDraft(amountCents: 4500, categorySlug: 'transporte', source: EntrySource.voice),
      );

      // Act
      await tester.tap(find.text(Money.format(4500)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '52,30');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(TextField), findsNothing);
      expect(find.text(Money.format(5230)), findsOneWidget);
    });

    testWidgets('tocar na categoria permite trocar', (tester) async {
      // Arrange
      await pumpSheet(
        tester,
        EntryDraft(amountCents: 4500, categorySlug: 'transporte', source: EntrySource.voice),
      );

      // Act
      await tester.tap(find.text('Categoria'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mercado'));
      await tester.pumpAndSettle();
      await tester.tap(button('Confirmar'));
      await tester.pumpAndSettle();

      // Assert
      expect(deps.entries.entries.single.categoryId, TestData.market.id);
    });

    testWidgets('parcelado em 3x mostra o valor de cada parcela', (tester) async {
      // Arrange
      await pumpSheet(
        tester,
        EntryDraft(amountCents: 60000, categorySlug: 'transporte', source: EntrySource.voice),
      );

      // Act
      await tester.tap(find.text('Pagamento'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Parcelado'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mais vezes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Crédito · 3x'), findsOneWidget);
      expect(find.text('3x de ${Money.format(20000)}'), findsOneWidget);
      expect(find.textContaining('As parcelas aparecem em Custos fixos'), findsOneWidget);
    });
  });

  group('ConfirmEntrySheet cancelar custo fixo', () {
    final cancelDraft = EntryDraft(
      action: DraftAction.cancelFixed,
      fixedName: 'netflix',
      transcript: 'cancelei a netflix',
      source: EntrySource.voice,
    );

    setUp(() {
      deps.recurrences.recurrences.addAll([
        TestData.recurrence(id: 1, description: 'Spotify'),
        TestData.recurrence(id: 2, description: 'Netflix'),
      ]);
    });

    testWidgets('pergunta só pelo custo encontrado', (tester) async {
      // Arrange
      final draft = cancelDraft;

      // Act
      await pumpSheet(tester, draft);

      // Assert
      expect(find.text('Cancelar custo fixo?'), findsOneWidget);
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('Spotify'), findsNothing);
      expect(find.text('Valor'), findsNothing);
    });

    testWidgets('"Escolher outro" mostra os demais custos fixos', (tester) async {
      // Arrange
      await pumpSheet(tester, cancelDraft);

      // Act
      await tester.tap(find.text('Não é esse? Escolher outro'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Spotify'), findsOneWidget);
    });

    testWidgets('"Sim, cancelar" cancela sem lançar nada', (tester) async {
      // Arrange
      await pumpSheet(tester, cancelDraft);

      // Act
      await tester.tap(find.text('Sim, cancelar'));
      await tester.pumpAndSettle();

      // Assert
      expect(deps.recurrences.byId(2).endDate, isNotNull);
      expect(deps.entries.entries, isEmpty);
      expect(saved, 1);
    });
  });

  group('ConfirmEntrySheet reserva de emergência', () {
    testWidgets('guardar mostra valor e data, sem categoria', (tester) async {
      // Arrange
      final draft = EntryDraft(
        action: DraftAction.reserve,
        reserveMove: ReserveMove.deposit,
        amountCents: 50000,
        source: EntrySource.voice,
      );

      // Act
      await pumpSheet(tester, draft);

      // Assert
      expect(find.text('Reserva de emergência'), findsOneWidget);
      expect(find.text(Money.format(50000)), findsOneWidget);
      expect(find.text('Categoria'), findsNothing);
      expect(find.text('Sai do saldo do mês e entra na reserva.'), findsOneWidget);
    });

    testWidgets('"Guardar" grava na reserva e não lança gasto', (tester) async {
      // Arrange
      await pumpSheet(
        tester,
        EntryDraft(
          action: DraftAction.reserve,
          reserveMove: ReserveMove.deposit,
          amountCents: 50000,
          source: EntrySource.voice,
        ),
      );

      // Act
      await tester.tap(button('Guardar'));
      await tester.pumpAndSettle();

      // Assert
      expect(await deps.reserve.total(), 50000);
      expect(deps.entries.entries, isEmpty);
      expect(saved, 1);
    });

    testWidgets('corrigir o total mostra o total de hoje e esconde a data', (tester) async {
      // Arrange
      await deps.reserve.deposit(120000, DateTime(2026, 12, 1));

      // Act
      await pumpSheet(
        tester,
        EntryDraft(
          action: DraftAction.reserve,
          reserveMove: ReserveMove.adjust,
          amountCents: 1000000,
          source: EntrySource.voice,
        ),
      );

      // Assert
      expect(find.text('total da reserva'), findsOneWidget);
      expect(find.text('Data'), findsNothing);
      expect(find.textContaining('hoje: ${Money.format(120000)}'), findsOneWidget);
      expect(button('Atualizar'), findsOneWidget);
    });
  });
}
