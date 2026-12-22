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
import 'package:clt/views/entry/manual_entry_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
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
  Future<void> deposit(int cents, DateTime date, {String? note, bool byVoice = false}) async =>
      deposits.add(cents);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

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

  testWidgets('voz: "Entendi assim" com produto e lugar opcionais; confirma com um toque', (
    tester,
  ) async {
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

    expect(find.text('Entendi assim'), findsOneWidget);
    expect(find.text('Tudo preenchido'), findsOneWidget);
    expect(find.text(Money.format(4500)), findsOneWidget);
    expect(find.text('despesa'), findsOneWidget);
    expect(find.text('Combustível'), findsOneWidget);
    expect(find.text('Posto'), findsOneWidget);
    expect(find.text('Transporte'), findsOneWidget);
    expect(find.textContaining('Hoje'), findsOneWidget);
    expect(find.text('À vista'), findsOneWidget);
    expect(find.byType(TextField), findsNothing); // nada de formulário aberto

    await tester.tap(find.text('Falar de novo'));
    expect(recordAgain, 1);

    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(entries.inserted.single.amountCents, 4500);
    expect(entries.inserted.single.description, 'Combustível');
    expect(entries.inserted.single.place, 'Posto');
  });

  testWidgets('sem lugar nem produto ainda dá para confirmar (só valor, categoria e data)', (
    tester,
  ) async {
    await pump(
      tester,
      EntryDraft(amountCents: 4500, categorySlug: 'transporte', source: EntrySource.voice),
      voice: true,
    );
    expect(find.text('Opcional'), findsNWidgets(2)); // Produto e Lugar
    final confirm = find.widgetWithText(FilledButton, 'Confirmar');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
  });

  testWidgets('sem categoria, o botão diz o que falta', (tester) async {
    await pump(tester, EntryDraft(amountCents: 4500, source: EntrySource.voice), voice: true);
    expect(find.text('Falta a categoria'), findsNWidgets(2)); // selo e botão
    final button = find.widgetWithText(FilledButton, 'Falta a categoria');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });

  testWidgets('corrige valor e categoria tocando no item', (tester) async {
    await pump(
      tester,
      EntryDraft(amountCents: 4500, categorySlug: 'transporte', source: EntrySource.voice),
      voice: true,
    );

    await tester.tap(find.text(Money.format(4500)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '52,30');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text(Money.format(5230)), findsOneWidget);

    await tester.tap(find.text('Categoria'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    expect(find.text('Mercado'), findsOneWidget); // a folha fechou; o chip mostra Mercado

    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
    await tester.pumpAndSettle();
    expect(entries.inserted.single.amountCents, 5230);
    expect(entries.inserted.single.categoryId, 2);
  });

  testWidgets('pagamento: à vista por padrão; parcelado em 3x mostra as parcelas', (tester) async {
    await pump(
      tester,
      EntryDraft(amountCents: 60000, categorySlug: 'transporte', source: EntrySource.voice),
      voice: true,
    );
    expect(find.text('À vista'), findsOneWidget);

    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Parcelado'));
    await tester.pumpAndSettle();
    expect(find.text('2x de ${Money.format(30000)}'), findsWidgets); // na folha e no card
    await tester.tap(find.byTooltip('Mais vezes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pronto'));
    await tester.pumpAndSettle();

    expect(find.text('Crédito · 3x'), findsOneWidget);
    expect(find.text('total'), findsOneWidget); // o número grande é o total
    expect(find.text('3x de ${Money.format(20000)}'), findsOneWidget);
    expect(find.textContaining('As parcelas aparecem em Custos fixos'), findsOneWidget);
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

  testWidgets('"coloquei 500 na reserva": card com valor e data, e guarda', (tester) async {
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
    expect(find.text(Money.format(50000)), findsOneWidget); // sem sinal de gasto
    expect(find.text('Categoria'), findsNothing);
    expect(find.text('Sai do saldo do mês e entra na reserva.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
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
    expect(find.text('total da reserva'), findsOneWidget);
    expect(find.text('Data'), findsNothing);
    expect(find.textContaining('hoje: ${Money.format(120000)}'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Atualizar'), findsOneWidget);
  });

  group('Lançar digitando', () {
    Future<void> pumpManual(WidgetTester tester, EntryDraft draft) async {
      // Tela de celular (412×915), como no mídia kit.
      tester.view.physicalSize = const Size(1236, 2745);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      entries = _Entries();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CategoryRepository>.value(value: _Categories()),
            Provider<EntryRepository>.value(value: entries),
            Provider<RecurrenceRepository>.value(value: _Recurrences()),
            Provider<SalaryRepository>.value(value: _Salaries()),
            Provider<ReserveRepository>.value(value: _Reserve()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: ManualEntryView(draft: draft),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    FilledButton bottomButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byType(FilledButton));

    testWidgets('o botão diz o que falta até ter valor e categoria', (tester) async {
      await pumpManual(tester, EntryDraft.manual(DateTime.now()));

      expect(find.text('Lançar digitando'), findsOneWidget);
      expect(find.text('Gastei'), findsOneWidget);
      expect(find.text('Recebi'), findsOneWidget);
      expect(find.text('Falta o valor'), findsOneWidget);
      expect(bottomButton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField).first, '30');
      await tester.pumpAndSettle();
      expect(find.text('Falta a categoria'), findsOneWidget);

      await tester.ensureVisible(find.text('Transporte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transporte'));
      await tester.pumpAndSettle();
      expect(find.text('Lançar'), findsOneWidget);
      expect(bottomButton(tester).onPressed, isNotNull);

      // "Onde" é opcional: lança sem ele.
      await tester.tap(find.text('Lançar'));
      await tester.pumpAndSettle();
      expect(entries.inserted.single.amountCents, 3000);
      expect(entries.inserted.single.place, isNull);
    });

    testWidgets('Recebi troca para as categorias de receita', (tester) async {
      await pumpManual(tester, EntryDraft.manual(DateTime.now()));
      await tester.tap(find.text('Recebi'));
      await tester.pumpAndSettle();
      expect(find.text('Salário'), findsOneWidget);
      expect(find.text('Transporte'), findsNothing);
      expect(find.text('Como pagou'), findsNothing);
    });
  });
}
