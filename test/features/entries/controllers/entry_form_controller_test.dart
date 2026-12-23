import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/controllers/entry_field.dart';
import 'package:clt/features/entries/controllers/payment_mode.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/models/payment_method.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/entry_form_harness.dart';
import '../../../support/test_data.dart';

void main() {
  final today = Dates.today();

  late EntryFormHarness harness;

  setUp(() => harness = EntryFormHarness());

  group('EntryFormController validação', () {
    test('pela voz, valor, categoria e data bastam para confirmar', () async {
      // Arrange
      final draft = EntryDraft(
        amountCents: 4500,
        categorySlug: 'transporte',
        source: EntrySource.voice,
      );

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.fromVoice, isTrue);
      expect(form.draft.date, today);
      expect(form.errors, isEmpty);
      expect(form.canConfirm, isTrue);
    });

    test('formulário manual vazio destaca valor e categoria', () async {
      // Arrange
      final draft = EntryDraft.manual(today);

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.isManual, isTrue);
      expect(form.errors.keys, containsAll([EntryField.amount, EntryField.category]));
      expect(form.canConfirm, isFalse);
    });

    test('preencher valor e categoria libera a confirmação', () async {
      // Arrange
      final form = await harness.openForm(EntryDraft.manual(today));

      // Act
      form
        ..setAmountText('45,90')
        ..selectCategory('transporte');

      // Assert
      expect(form.draft.amountCents, 4590);
      expect(form.canConfirm, isTrue);
    });

    test('data depois de amanhã bloqueia a confirmação', () async {
      // Arrange
      final form = await harness.openForm(EntryDraft(amountCents: 100, categorySlug: 'transporte'));

      // Act
      form.setDate(DateTime(today.year, today.month, today.day + 2));

      // Assert
      expect(form.errors[EntryField.date], isNotNull);
    });

    test('data de amanhã só mostra um aviso', () async {
      // Arrange
      final form = await harness.openForm(EntryDraft(amountCents: 100, categorySlug: 'transporte'));

      // Act
      form.setDate(DateTime(today.year, today.month, today.day + 1));

      // Assert
      expect(form.errors, isEmpty);
      expect(form.dateWarning, isNotNull);
    });
  });

  group('EntryFormController categoria e tipo', () {
    test('"Outro" mostra o nome sugerido junto da categoria', () async {
      // Arrange
      final draft = EntryDraft(amountCents: 8000, categorySlug: 'outro', customCategory: 'Hobbies');

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.errors, isEmpty);
      expect(form.categoryLabel, 'Outro · Hobbies');
    });

    test('escolher outra categoria descarta o nome sugerido', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(amountCents: 8000, categorySlug: 'outro', customCategory: 'Hobbies'),
      );

      // Act
      form.selectCategory('transporte');

      // Assert
      expect(form.draft.customCategory, isNull);
    });

    test('trocar para receita limpa a categoria de despesa e a recorrência', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(
          amountCents: 100,
          categorySlug: 'transporte',
          recurrence: RecurrenceKind.subscription,
          billingDay: 5,
        ),
      );

      // Act
      form.setType(EntryType.income);

      // Assert
      expect(form.selectedCategory, isNull);
      expect(form.draft.recurrence, RecurrenceKind.none);
      expect(form.categories.map((c) => c.slug), ['salario', 'outra_receita']);
    });
  });

  group('EntryFormController pagamento', () {
    test('compra à vista começa fora do crédito', () async {
      // Arrange
      final draft = EntryDraft(
        amountCents: 30000,
        categorySlug: 'transporte',
        paymentMethod: PaymentMethod.pix,
        source: EntrySource.voice,
      );

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.showPayment, isTrue);
      expect(form.isCredit, isFalse);
      expect(form.paymentMode, PaymentMode.cash);
    });

    test('crédito em 3x vira parcelado com o valor dividido', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(amountCents: 30000, categorySlug: 'transporte', source: EntrySource.voice),
      );

      // Act
      form
        ..setCredit(true)
        ..setCreditTimes(3);

      // Assert
      expect(form.draft.recurrence, RecurrenceKind.installment);
      expect(form.installmentPreview, (10000, 10000));
      expect(form.draft.billingDay, today.day);
    });

    test('voltar do crédito restaura o pagamento à vista', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(
          amountCents: 30000,
          categorySlug: 'transporte',
          paymentMethod: PaymentMethod.pix,
          source: EntrySource.voice,
        ),
      );
      form
        ..setCredit(true)
        ..setCreditTimes(3);

      // Act
      form.setCredit(false);

      // Assert
      expect(form.draft.paymentMethod, PaymentMethod.pix);
      expect(form.draft.recurrence, RecurrenceKind.none);
      expect(form.draft.installments, isNull);
    });

    test('assinatura mostra o pagamento como "Todo mês"', () async {
      // Arrange
      final draft = EntryDraft(
        amountCents: 100,
        categorySlug: 'transporte',
        recurrence: RecurrenceKind.subscription,
      );

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.paymentMode, PaymentMode.monthly);
    });

    for (final (name, draft) in [
      ('receita', EntryDraft(amountCents: 100, type: EntryType.income)),
      ('edição', EntryDraft(amountCents: 100, editingEntryId: 7)),
    ]) {
      test('$name não mostra a forma de pagamento', () async {
        // Arrange
        final initial = draft;

        // Act
        final form = await harness.openForm(initial);

        // Assert
        expect(form.showPayment, isFalse);
      });
    }
  });

  group('EntryFormController.confirm lançamento', () {
    test('salva com a descrição e o lugar vindos da IA', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(
          amountCents: 4500,
          description: 'Combustível',
          place: 'Posto',
          categorySlug: 'transporte',
          source: EntrySource.voice,
        ),
      );

      // Act
      final saved = await form.confirm();

      // Assert
      expect(saved, isTrue);
      expect(harness.entries.entries.single.description, 'Combustível');
      expect(harness.entries.entries.single.place, 'Posto');
      expect(harness.changes.count, 1);
    });

    test('sem descrição usa o nome da categoria', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(amountCents: 4500, categorySlug: 'transporte'),
      );

      // Act
      await form.confirm();

      // Assert
      expect(harness.entries.entries.single.description, 'Transporte');
    });

    test('em "Outro", o nome sugerido vira a descrição', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(amountCents: 8000, categorySlug: 'outro', customCategory: 'Hobbies'),
      );

      // Act
      await form.confirm();

      // Assert
      expect(harness.entries.entries.single.description, 'Hobbies');
      expect(harness.entries.entries.single.customCategory, 'Hobbies');
    });

    test('crédito à vista salva um lançamento só, marcado como crédito', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(amountCents: 5000, categorySlug: 'transporte'),
      );
      form.setCredit(true);

      // Act
      await form.confirm();

      // Assert
      expect(harness.entries.entries.single.paymentMethod, PaymentMethod.credit);
      expect(harness.recurrences.recurrences, isEmpty);
    });

    test('parcelado vira recorrência com o valor dividido, sem lançamento avulso', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(
          amountCents: 60000,
          categorySlug: 'transporte',
          recurrence: RecurrenceKind.installment,
          installments: 3,
          source: EntrySource.voice,
        ),
      );

      // Act
      await form.confirm();

      // Assert
      final recurrence = harness.recurrences.recurrences.single;
      expect(harness.entries.entries, isEmpty);
      expect(recurrence.amountCents, 20000);
      expect(recurrence.totalInstallments, 3);
      expect(recurrence.billingDay, today.day);
      expect(recurrence.description, 'Transporte');
    });

    test('receita em Salário vira o salário do mês da data', () async {
      // Arrange
      final form = await harness.openForm(
        EntryDraft(
          type: EntryType.income,
          amountCents: 450000,
          categorySlug: 'salario',
          date: DateTime(2026, 11, 30),
          source: EntrySource.voice,
        ),
      );

      // Act
      await form.confirm();

      // Assert
      expect(form.isSalary, isTrue);
      expect(harness.salaries.byMonth, {'2026-11': 450000});
      expect(harness.entries.entries, isEmpty);
    });

    test('editar um lançamento antigo de salário continua editando o lançamento', () async {
      // Arrange
      final draft = EntryDraft(
        type: EntryType.income,
        amountCents: 100,
        categorySlug: 'salario',
        editingEntryId: 3,
      );

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.isSalary, isFalse);
    });
  });

  group('EntryFormController cancelar custo fixo', () {
    EntryDraft cancelDraft(String? name) => EntryDraft(
      action: DraftAction.cancelFixed,
      fixedName: name,
      transcript: 'cancelei a netflix',
      source: EntrySource.voice,
    );

    setUp(() {
      harness.recurrences.recurrences.addAll([
        TestData.recurrence(id: 1, description: 'Spotify'),
        TestData.recurrence(id: 2, description: 'Netflix'),
        TestData.recurrence(id: 3, description: 'Aluguel', kind: RecurrenceKind.fixedBill),
      ]);
    });

    test('acha o custo pelo nome falado', () async {
      // Arrange
      final draft = cancelDraft('netflix');

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.isCancelFixed, isTrue);
      expect(form.selectedFixed?.description, 'Netflix');
      expect(form.canConfirm, isTrue);
    });

    test('confirmar cancela só o custo escolhido, sem lançar nada', () async {
      // Arrange
      final form = await harness.openForm(cancelDraft('netflix'));

      // Act
      await form.confirm();

      // Assert
      expect(harness.recurrences.byId(2).endDate, isNotNull);
      expect(harness.recurrences.byId(1).endDate, isNull);
      expect(harness.entries.entries, isEmpty);
    });

    test('nome não encontrado espera a pessoa escolher', () async {
      // Arrange
      final form = await harness.openForm(cancelDraft('Disney+'));

      // Act
      final before = form.canConfirm;
      form.selectFixed(1);

      // Assert
      expect(before, isFalse);
      expect(form.canConfirm, isTrue);
    });
  });

  group('EntryFormController reserva de emergência', () {
    EntryDraft reserveDraft(ReserveMove move, int? cents) => EntryDraft(
      action: DraftAction.reserve,
      reserveMove: move,
      amountCents: cents,
      transcript: 'coloquei na reserva',
      source: EntrySource.voice,
    );

    test('guardar só pede valor e não lança gasto', () async {
      // Arrange
      final form = await harness.openForm(reserveDraft(ReserveMove.deposit, 50000));

      // Act
      await form.confirm();

      // Assert
      final movement = harness.reserve.movements.single;
      expect(form.isReserve, isTrue);
      expect(movement.kind, ReserveMove.deposit);
      expect(movement.amountCents, 50000);
      expect(movement.byVoice, isTrue);
      expect(harness.entries.entries, isEmpty);
    });

    test('sem valor a confirmação fica bloqueada', () async {
      // Arrange
      final draft = reserveDraft(ReserveMove.deposit, null);

      // Act
      final form = await harness.openForm(draft);

      // Assert
      expect(form.canConfirm, isFalse);
    });

    test('trocar para retirar grava uma retirada', () async {
      // Arrange
      final form = await harness.openForm(reserveDraft(ReserveMove.deposit, 20000));

      // Act
      form.setReserveMove(ReserveMove.withdraw);
      await form.confirm();

      // Assert
      expect(harness.reserve.movements.single.amountCents, -20000);
    });

    test('mostra o total atual da reserva', () async {
      // Arrange
      await harness.reserve.deposit(100000, today);

      // Act
      final form = await harness.openForm(reserveDraft(ReserveMove.adjust, 20000));

      // Assert
      expect(form.reserveTotalCents, 100000);
    });
  });
}
