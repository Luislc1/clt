import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/data/repositories/category_repository.dart';
import 'package:clt/data/repositories/entry_repository.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/data/repositories/reserve_repository.dart';
import 'package:clt/data/repositories/salary_repository.dart';
import 'package:clt/models/category.dart';
import 'package:clt/models/entry.dart';
import 'package:clt/models/entry_draft.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/models/recurrence.dart';
import 'package:clt/models/reserve_movement.dart';
import 'package:clt/views/entry/confirm_entry_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _categories = [
  EntryCategory(
    id: 1,
    slug: 'transporte',
    name: 'Transporte',
    kind: EntryType.expense,
    icon: 'directions_car',
  ),
  EntryCategory(
    id: 2,
    slug: 'mercado',
    name: 'Mercado',
    kind: EntryType.expense,
    icon: 'shopping_cart',
  ),
  EntryCategory(id: 3, slug: 'salario', name: 'Salário', kind: EntryType.income, icon: 'payments'),
];

class _Categories extends Fake implements CategoryRepository {
  @override
  Future<List<EntryCategory>> all({EntryType? kind}) async => _categories;
}

class _Entries extends Fake implements EntryRepository {
  final inserted = <Entry>[];

  @override
  Future<int> insert(Entry entry) async {
    inserted.add(entry);
    return 1;
  }
}

class _Recurrences extends Fake implements RecurrenceRepository {
  final cancelled = <int>[];

  @override
  Future<List<Recurrence>> active() async => [
    for (final (id, name) in [(1, 'Spotify'), (2, 'Netflix')])
      Recurrence(
        id: id,
        kind: RecurrenceKind.subscription,
        description: name,
        amountCents: 5590,
        categoryId: 1,
        channel: Channel.online,
        billingDay: 12,
        startDate: DateTime(2026, 1, 12),
      ),
  ];

  @override
  Future<void> cancel(int id, DateTime today) async => cancelled.add(id);
}

class _Salaries extends Fake implements SalaryRepository {}

class _Reserve extends Fake implements ReserveRepository {
  final deposits = <int>[];

  @override
  Future<int> total() async => 120000;
  @override
  Future<void> deposit(int cents, DateTime date, {String? note}) async => deposits.add(cents);
}

void main() {
  late _Entries entries;
  late _Recurrences recurrences;
  late _Reserve reserve;
  late int saved;
  late int recordAgain;

  Future<void> pump(WidgetTester tester, EntryDraft draft, {bool voice = false}) async {
    entries = _Entries();
    recurrences = _Recurrences();
    reserve = _Reserve();
    saved = 0;
    recordAgain = 0;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CategoryRepository>.value(value: _Categories()),
          Provider<EntryRepository>.value(value: entries),
          Provider<RecurrenceRepository>.value(value: recurrences),
          Provider<SalaryRepository>.value(value: _Salaries()),
          Provider<ReserveRepository>.value(value: reserve),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Material(
                child: ConfirmEntrySheet(
                  draft: draft,
                  onSaved: () => saved++,
                  onClose: () {},
                  onRecordAgain: voice ? () => recordAgain++ : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('voz: mostra só valor, categoria e data e lança com um toque', (tester) async {
    await pump(
      tester,
      EntryDraft(
        amountCents: 4500,
        description: 'Combustível',
        place: 'Posto',
        categorySlug: 'transporte',
        source: EntrySource.voice,
        transcript: 'Gastei 45 no posto hoje',
      ),
      voice: true,
    );

    expect(find.text('Os dados estão certos?'), findsOneWidget);
    expect(find.text('Valor'), findsOneWidget);
    expect(find.text('Categoria'), findsOneWidget);
    expect(find.text('Data'), findsOneWidget);
    expect(find.text('Transporte'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    // Nada de produto, lugar, canal ou pagamento na tela.
    expect(find.text('Posto'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Despesa'), findsNothing);

    await tester.tap(find.text('Gravar de novo'));
    expect(recordAgain, 1);

    await tester.tap(find.text('Sim, lançar'));
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(entries.inserted.single.amountCents, 4500);
    expect(entries.inserted.single.description, 'Combustível');
  });

  testWidgets('corrige valor e categoria tocando no item', (tester) async {
    await pump(
      tester,
      EntryDraft(amountCents: 4500, categorySlug: 'transporte', source: EntrySource.voice),
      voice: true,
    );

    await tester.tap(find.text('Valor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '52,30');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Categoria'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Mercado'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.text('Sim, lançar'));
    await tester.pumpAndSettle();
    expect(entries.inserted.single.amountCents, 5230);
    expect(entries.inserted.single.categoryId, 2);
  });

  testWidgets('manual: abre digitando o valor e com a lista de categorias', (tester) async {
    await pump(tester, EntryDraft.manual(DateTime.now()));

    expect(find.text('Novo lançamento'), findsOneWidget);
    expect(find.text('Despesa'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
    final lancar = find.widgetWithText(FilledButton, 'Lançar');
    expect(tester.widget<FilledButton>(lancar).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '30');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Transporte'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(lancar).onPressed, isNotNull);

    await tester.tap(find.text('Receita'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Salário'), findsOneWidget);
    expect(tester.widget<FilledButton>(lancar).onPressed, isNull);
  });

  testWidgets('pagamento: à vista por padrão; trocar para crédito em 2x', (tester) async {
    await pump(
      tester,
      EntryDraft(amountCents: 60000, categorySlug: 'transporte', source: EntrySource.voice),
      voice: true,
    );
    expect(find.text('À vista'), findsOneWidget);

    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crédito'));
    await tester.pumpAndSettle();
    expect(find.text('Crédito à vista'), findsOneWidget);

    await tester.tap(find.byTooltip('Mais vezes'));
    await tester.pumpAndSettle();
    expect(find.text('Crédito em 2x de ${Money.format(30000)}'), findsOneWidget);
    expect(find.text('Valor total'), findsOneWidget);
  });

  testWidgets('"cancelei a Netflix": card pergunta qual e cancela com um toque', (tester) async {
    await pump(
      tester,
      EntryDraft(
        action: DraftAction.cancelFixed,
        fixedName: 'netflix',
        transcript: 'cancelei a netflix',
        source: EntrySource.voice,
      ),
      voice: true,
    );
    expect(find.text('Cancelar custo fixo?'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Spotify'), findsNothing); // achou pelo nome: só ele
    expect(find.text('Valor'), findsNothing);
    await tester.tap(find.text('Não é esse? Escolher outro'));
    await tester.pumpAndSettle();
    expect(find.text('Spotify'), findsOneWidget);

    await tester.tap(find.text('Sim, cancelar'));
    await tester.pumpAndSettle();
    expect(recurrences.cancelled, [2]);
    expect(entries.inserted, isEmpty);
    expect(saved, 1);
  });

  testWidgets('"coloquei 500 na reserva": card só com valor e data e guarda', (tester) async {
    await pump(
      tester,
      EntryDraft(
        action: DraftAction.reserve,
        reserveMove: ReserveMove.deposit,
        amountCents: 50000,
        transcript: 'coloquei 500 na reserva',
        source: EntrySource.voice,
      ),
      voice: true,
    );
    expect(find.text('Reserva de emergência'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
    expect(find.text(Money.format(50000)), findsOneWidget); // sem sinal de gasto
    expect(find.text('Categoria'), findsNothing);
    expect(find.text('Sai do saldo do mês e entra na reserva.'), findsOneWidget);

    await tester.tap(find.text('Sim, guardar'));
    await tester.pumpAndSettle();
    expect(reserve.deposits, [50000]);
    expect(entries.inserted, isEmpty);
    expect(saved, 1);
  });

  testWidgets('corrigir o total mostra o total de hoje e esconde a data', (tester) async {
    await pump(
      tester,
      EntryDraft(
        action: DraftAction.reserve,
        reserveMove: ReserveMove.adjust,
        amountCents: 1000000,
        source: EntrySource.voice,
      ),
      voice: true,
    );
    expect(find.text('Total da reserva'), findsOneWidget);
    expect(find.text('Data'), findsNothing);
    expect(find.textContaining('hoje: ${Money.format(120000)}'), findsOneWidget);
    expect(find.text('Sim, atualizar'), findsOneWidget);
  });
}
