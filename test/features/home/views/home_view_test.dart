import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/widgets/bottom_nav.dart';
import 'package:clt/features/assistant/views/api_key_view.dart';
import 'package:clt/features/investments/views/investments_view.dart';
import 'package:clt/features/recurrences/views/recurrences_view.dart';
import 'package:clt/features/settings/views/settings_view.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/entries/views/manual_entry_view.dart';
import 'package:clt/features/history/views/history_view.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/views/home_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_data.dart';
import '../../../support/test_dependencies.dart';

void main() {
  final today = Dates.today();
  final monthName = Dates.monthName(today);

  late TestDependencies deps;

  Future<void> pumpHome(WidgetTester tester) =>
      tester.pumpApp(const HomeView(), providers: deps.providers(), size: const Size(400, 1600));

  setUp(() => deps = TestDependencies());

  group('HomeView mês vazio', () {
    testWidgets('mostra a dica de como lançar por voz', (tester) async {
      // Arrange
      deps.entries.entries.clear();

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Nada lançado em $monthName'), findsOneWidget);
      expect(find.text('Segure o microfone e fale: “gastei 45 no posto”.'), findsOneWidget);
      expect(find.text('Ver todos'), findsNothing);
    });

    testWidgets('sem custos fixos nem reserva mostra os convites', (tester) async {
      // Arrange
      deps.recurrences.recurrences.clear();

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Nenhum ainda'), findsOneWidget);
      expect(find.text('Toque para guardar'), findsOneWidget);
    });
  });

  group('HomeView custos fixos pendentes', () {
    testWidgets('avisa o custo fixo vencido que não foi lançado', (tester) async {
      // Arrange
      deps.recurrences.recurrences.add(
        TestData.recurrence(
          id: 1,
          billingDay: 1,
          startDate: DateTime(2026),
          description: 'Aluguel',
        ),
      );

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Aluguel não lançado em $monthName'), findsOneWidget);
    });
  });

  group('HomeView com dados', () {
    testWidgets('lista os lançamentos do mês', (tester) async {
      // Arrange
      await deps.entries.insert(TestData.entry(description: 'Feira', date: today));

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Feira'), findsOneWidget);
      expect(find.text('Ver todos'), findsOneWidget);
    });

    testWidgets('mostra quanto sobrou no mês', (tester) async {
      // Arrange
      deps.reports.setSummary(today, incomeCents: 30000, expenseCents: 10000);

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Sobrou em $monthName'), findsOneWidget);
    });

    testWidgets('mostra quanto faltou no mês', (tester) async {
      // Arrange
      deps.reports.setSummary(today, expenseCents: 10000);

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Faltou em $monthName'), findsOneWidget);
    });

    testWidgets('mostra a próxima cobrança fixa', (tester) async {
      // Arrange
      deps.recurrences
        ..recurrences.add(
          TestData.recurrence(
            id: 1,
            billingDay: 1,
            startDate: DateTime(2026),
            description: 'Netflix',
          ),
        )
        ..markLaunched(1, today);

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.textContaining('Próximo: Netflix, dia 1'), findsOneWidget);
    });

    testWidgets('mostra "Para onde foi" quando há gastos por categoria', (tester) async {
      // Arrange
      deps.reports.categoryTotals = const [
        CategoryTotal(
          categoryId: 2,
          slug: 'mercado',
          name: 'Mercado',
          icon: 'shopping_cart',
          totalCents: 12000,
        ),
      ];

      // Act
      await pumpHome(tester);

      // Assert
      expect(find.text('Para onde foi'), findsOneWidget);
    });
  });

  group('HomeView navegação', () {
    testWidgets('"Ver todos" abre o histórico do mês', (tester) async {
      // Arrange
      await deps.entries.insert(TestData.entry(description: 'Feira', date: today));
      await pumpHome(tester);

      // Act
      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(HistoryView), findsOneWidget);
    });

    testWidgets('"Lançar digitando" abre o formulário', (tester) async {
      // Arrange
      await pumpHome(tester);

      // Act
      await tester.tap(find.byTooltip('Lançar digitando'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ManualEntryView), findsOneWidget);
    });

    testWidgets('microfone sem chave da IA leva para a configuração', (tester) async {
      // Arrange
      await pumpHome(tester);

      // Act
      await tester.tap(find.bySemanticsLabel('Segure para falar um gasto'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Configure a chave da IA para lançar por voz.'), findsOneWidget);
      expect(find.byType(ApiKeyView), findsOneWidget);
    });

    testWidgets('microfone sem internet abre o formulário', (tester) async {
      // Arrange
      await deps.saveApiKey();
      deps.connectivity.online = false;
      await pumpHome(tester);

      // Act
      await tester.tap(find.bySemanticsLabel('Segure para falar um gasto'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Sem conexão: lance digitando'), findsOneWidget);
      expect(find.byType(ManualEntryView), findsOneWidget);
    });

    final destinations = {
      'Fixos': RecurrencesView,
      'Reserva': InvestmentsView,
      'Ajustes': SettingsView,
    };

    for (final MapEntry(key: label, value: view) in destinations.entries) {
      testWidgets('"$label" na barra de baixo abre a tela certa', (tester) async {
        // Arrange
        await pumpHome(tester);

        // Act
        await tester.tap(
          find.descendant(of: find.byType(AppBottomNav), matching: find.text(label)),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(view), findsOneWidget);
      });
    }
  });

  group('HomeView salário', () {
    testWidgets('informar o salário entra no saldo do mês', (tester) async {
      // Arrange
      await pumpHome(tester);
      await tester.tap(find.text('Informar salário de $monthName'));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(find.byType(TextField), '4500');
      await tester.pump();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      // Assert
      expect(await deps.salaries.of(today), 450000);
      expect(find.text(Money.format(450000)), findsWidgets);
    });
  });
}
