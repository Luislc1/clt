import 'package:clt/controllers/entry_form_controller.dart';
import 'package:clt/core/utils/dates.dart';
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
import 'package:flutter_test/flutter_test.dart';

const _categories = [
  EntryCategory(id: 1, slug: 'transporte', name: 'Transporte', kind: EntryType.expense, icon: ''),
  EntryCategory(id: 2, slug: 'outro', name: 'Outro', kind: EntryType.expense, icon: ''),
  EntryCategory(id: 3, slug: 'salario', name: 'Salário', kind: EntryType.income, icon: ''),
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
    return inserted.length;
  }
}

class _Salaries extends Fake implements SalaryRepository {
  final saved = <String, int>{};

  @override
  Future<void> set(DateTime date, int amountCents) async =>
      saved[Dates.refMonth(date)] = amountCents;
}

/// Reserva em memória: registra cada chamada.
class _Reserve extends Fake implements ReserveRepository {
  int current = 100000;
  final calls = <String>[];

  @override
  Future<int> total() async => current;
  @override
  Future<void> deposit(int cents, DateTime date, {String? note, bool byVoice = false}) async =>
      calls.add('+$cents${byVoice ? ' voz' : ''}');
  @override
  Future<void> withdraw(int cents, DateTime date, {String? note, bool byVoice = false}) async =>
      calls.add('-$cents${byVoice ? ' voz' : ''}');
  @override
  Future<void> setTotal(int cents, DateTime date, {bool byVoice = false}) async =>
      calls.add('=$cents${byVoice ? ' voz' : ''}');
}

class _Recurrences extends Fake implements RecurrenceRepository {
  final inserted = <Recurrence>[];
  List<Recurrence> activeList = const [];
  final cancelled = <int>[];

  @override
  Future<List<Recurrence>> active() async => activeList;

  @override
  Future<void> cancel(int id, DateTime today) async => cancelled.add(id);

  @override
  Future<int> insert(Recurrence r) async {
    inserted.add(r);
    return inserted.length;
  }

  @override
  Future<int> materializeDue(DateTime today) async => 0;
}

Recurrence _fixed(int id, String name, {RecurrenceKind kind = RecurrenceKind.subscription}) =>
    Recurrence(
      id: id,
      kind: kind,
      description: name,
      amountCents: 5590,
      categoryId: 1,
      channel: Channel.online,
      billingDay: 12,
      startDate: DateTime(2026, 1, 12),
    );

void main() {
  late _Entries entries;
  late _Recurrences recurrences;
  late _Salaries salaries;
  late _Reserve reserve;

  Future<EntryFormController> controllerFor(EntryDraft draft) async {
    final c = EntryFormController(
      draft: draft,
      categories: _Categories(),
      entries: entries,
      recurrences: recurrences,
      salaries: salaries,
      reserve: reserve,
    );
    await c.init();
    return c;
  }

  setUp(() {
    entries = _Entries();
    recurrences = _Recurrences();
    salaries = _Salaries();
    reserve = _Reserve();
  });

  test('voz: só valor, categoria e data são obrigatórios (sem produto e sem lugar)', () async {
    final c = await controllerFor(
      EntryDraft(amountCents: 4500, categorySlug: 'transporte', source: EntrySource.voice),
    );
    expect(c.fromVoice, isTrue);
    expect(c.draft.date, Dates.today());
    expect(c.errors, isEmpty);
    expect(c.canConfirm, isTrue);
  });

  test('falta valor: destaca e libera depois de digitar', () async {
    final c = await controllerFor(EntryDraft.manual(Dates.today()));
    expect(c.isManual, isTrue);
    expect(c.errors.keys, containsAll([EntryField.amount, EntryField.category]));
    c.setAmountText('45,90');
    c.selectCategory('transporte');
    expect(c.draft.amountCents, 4590);
    expect(c.canConfirm, isTrue);
  });

  test('data além de amanhã bloqueia; amanhã só avisa', () async {
    final c = await controllerFor(EntryDraft(amountCents: 100, categorySlug: 'transporte'));
    final today = Dates.today();
    c.setDate(DateTime(today.year, today.month, today.day + 2));
    expect(c.errors[EntryField.date], isNotNull);
    c.setDate(DateTime(today.year, today.month, today.day + 1));
    expect(c.errors, isEmpty);
    expect(c.dateWarning, isNotNull);
  });

  test('salva com a descrição da IA, ou o nome da categoria quando não houver', () async {
    var c = await controllerFor(
      EntryDraft(
        amountCents: 4500,
        description: 'Combustível',
        place: 'Posto',
        categorySlug: 'transporte',
        source: EntrySource.voice,
      ),
    );
    expect(await c.confirm(), isTrue);
    expect(entries.inserted.last.description, 'Combustível');
    expect(entries.inserted.last.place, 'Posto');

    c = await controllerFor(EntryDraft(amountCents: 4500, categorySlug: 'transporte'));
    expect(await c.confirm(), isTrue);
    expect(entries.inserted.last.description, 'Transporte');
  });

  test('"Outro" sem texto obrigatório; o nome sugerido vira a descrição', () async {
    final c = await controllerFor(
      EntryDraft(amountCents: 8000, categorySlug: 'outro', customCategory: 'Hobbies'),
    );
    expect(c.errors, isEmpty);
    expect(c.categoryLabel, 'Outro · Hobbies');
    expect(await c.confirm(), isTrue);
    expect(entries.inserted.last.description, 'Hobbies');
    expect(entries.inserted.last.customCategory, 'Hobbies');

    c.selectCategory('transporte');
    expect(c.draft.customCategory, isNull);
  });

  test('trocar para receita limpa a categoria de despesa e a recorrência', () async {
    final c = await controllerFor(
      EntryDraft(
        amountCents: 100,
        categorySlug: 'transporte',
        recurrence: RecurrenceKind.subscription,
        billingDay: 5,
      ),
    );
    c.setType(EntryType.income);
    expect(c.selectedCategory, isNull);
    expect(c.draft.recurrence, RecurrenceKind.none);
    expect(c.categories.map((e) => e.slug), ['salario']);
  });

  test('parcelado vindo da voz vira recorrência com o valor dividido', () async {
    final c = await controllerFor(
      EntryDraft(
        amountCents: 60000,
        categorySlug: 'transporte',
        recurrence: RecurrenceKind.installment,
        installments: 3,
        source: EntrySource.voice,
      ),
    );
    expect(c.installmentPreview, (20000, 20000));
    expect(await c.confirm(), isTrue);
    expect(entries.inserted, isEmpty);
    final r = recurrences.inserted.single;
    expect(r.amountCents, 20000);
    expect(r.totalInstallments, 3);
    expect(r.billingDay, Dates.today().day);
    expect(r.description, 'Transporte');
  });

  test('pagamento: à vista por padrão; crédito em 3x vira parcelado e volta', () async {
    final c = await controllerFor(
      EntryDraft(
        amountCents: 30000,
        categorySlug: 'transporte',
        paymentMethod: PaymentMethod.pix,
        source: EntrySource.voice,
      ),
    );
    expect(c.showPayment, isTrue);
    expect(c.isCredit, isFalse);

    c.setCredit(true);
    expect(c.creditTimes, 1);
    expect(c.draft.recurrence, RecurrenceKind.none);

    c.setCreditTimes(3);
    expect(c.draft.recurrence, RecurrenceKind.installment);
    expect(c.installmentPreview, (10000, 10000));
    expect(c.draft.billingDay, Dates.today().day);

    c.setCredit(false);
    expect(c.draft.paymentMethod, PaymentMethod.pix); // volta ao que a IA entendeu
    expect(c.draft.recurrence, RecurrenceKind.none);
    expect(c.draft.installments, isNull);
  });

  test('crédito à vista salva um lançamento só, marcado como crédito', () async {
    final c = await controllerFor(EntryDraft(amountCents: 5000, categorySlug: 'transporte'));
    c.setCredit(true);
    expect(await c.confirm(), isTrue);
    expect(entries.inserted.single.paymentMethod, PaymentMethod.credit);
    expect(recurrences.inserted, isEmpty);
  });

  test('assinatura mostra Pagamento como "Todo mês"; receita e edição não mostram', () async {
    var c = await controllerFor(
      EntryDraft(
        amountCents: 100,
        categorySlug: 'transporte',
        recurrence: RecurrenceKind.subscription,
      ),
    );
    expect(c.showPayment, isTrue);
    expect(c.paymentMode, PaymentMode.monthly);
    c = await controllerFor(EntryDraft(amountCents: 100, type: EntryType.income));
    expect(c.showPayment, isFalse);
    c = await controllerFor(EntryDraft(amountCents: 100, editingEntryId: 7));
    expect(c.showPayment, isFalse);
  });

  test('receita em Salário vira o salário do mês da data, não um lançamento', () async {
    final c = await controllerFor(
      EntryDraft(
        type: EntryType.income,
        amountCents: 450000,
        categorySlug: 'salario',
        date: DateTime(2026, 11, 30),
        source: EntrySource.voice,
      ),
    );
    expect(c.isSalary, isTrue);
    expect(await c.confirm(), isTrue);
    expect(salaries.saved, {'2026-11': 450000});
    expect(entries.inserted, isEmpty);
  });

  test('editar um lançamento antigo de salário continua editando o lançamento', () async {
    final c = await controllerFor(
      EntryDraft(
        type: EntryType.income,
        amountCents: 100,
        categorySlug: 'salario',
        editingEntryId: 3,
      ),
    );
    expect(c.isSalary, isFalse);
  });

  group('cancelar custo fixo por voz', () {
    EntryDraft cancelDraft(String? name) => EntryDraft(
      action: DraftAction.cancelFixed,
      fixedName: name,
      transcript: 'cancelei a netflix',
      source: EntrySource.voice,
    );

    test('acha pelo nome falado e cancela só esse, sem lançar nada', () async {
      recurrences.activeList = [_fixed(1, 'Spotify'), _fixed(2, 'Netflix'), _fixed(3, 'Aluguel')];
      final c = await controllerFor(cancelDraft('netflix'));
      expect(c.isCancelFixed, isTrue);
      expect(c.selectedFixed?.description, 'Netflix');
      expect(c.canConfirm, isTrue);
      expect(await c.confirm(), isTrue);
      expect(recurrences.cancelled, [2]);
      expect(entries.inserted, isEmpty);
    });

    test('nome não encontrado: nada marcado e o botão espera a escolha', () async {
      recurrences.activeList = [_fixed(1, 'Spotify')];
      final c = await controllerFor(cancelDraft('Disney+'));
      expect(c.selectedFixed, isNull);
      expect(c.canConfirm, isFalse);
      c.selectFixed(1);
      expect(c.canConfirm, isTrue);
    });

    test('casa nomes com acento, caixa e partes', () {
      final options = [
        _fixed(1, 'Conta de Água'),
        _fixed(2, 'Academia Smart Fit'),
        _fixed(3, 'Luz'),
      ];
      expect(EntryFormController.matchFixed('conta de agua', options)?.id, 1);
      expect(EntryFormController.matchFixed('Smart Fit', options)?.id, 2);
      expect(EntryFormController.matchFixed('Luz (conta fixa)', options)?.id, 3);
      expect(EntryFormController.matchFixed('Netflix', options), isNull);
      expect(EntryFormController.matchFixed(null, options), isNull);
    });
  });

  group('reserva de emergência', () {
    EntryDraft reserveDraft(ReserveMove move, int? cents) => EntryDraft(
      action: DraftAction.reserve,
      reserveMove: move,
      amountCents: cents,
      transcript: 'coloquei na reserva',
      source: EntrySource.voice,
    );

    test('guardar só pede valor; não precisa de categoria e não lança gasto', () async {
      final c = await controllerFor(reserveDraft(ReserveMove.deposit, 50000));
      expect(c.isReserve, isTrue);
      expect(c.errors, isEmpty);
      expect(c.draft.date, Dates.today());
      expect(await c.confirm(), isTrue);
      expect(reserve.calls, ['+50000 voz']); // o histórico mostra "por voz"
      expect(entries.inserted, isEmpty);
    });

    test('sem valor o botão fica desabilitado', () async {
      final c = await controllerFor(reserveDraft(ReserveMove.deposit, null));
      expect(c.canConfirm, isFalse);
    });

    test('trocar para retirar ou corrigir o total muda a gravação', () async {
      final c = await controllerFor(reserveDraft(ReserveMove.deposit, 20000));
      expect(c.reserveTotalCents, 100000);
      c.setReserveMove(ReserveMove.withdraw);
      await c.confirm();
      c.setReserveMove(ReserveMove.adjust);
      await c.confirm();
      expect(reserve.calls, ['-20000 voz', '=20000 voz']);
    });
  });
}
