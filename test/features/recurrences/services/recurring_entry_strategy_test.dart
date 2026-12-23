import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/services/recurring_entry_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_recurrence_repository.dart';
import '../../../support/submissions.dart';

void main() {
  final date = DateTime(2026, 12, 21);

  group('RecurringEntryStrategy', () {
    test('aceita lançamento novo com recorrência', () {
      // Arrange
      final strategy = RecurringEntryStrategy(FakeRecurrenceRepository());
      final draft = EntryDraft(
        amountCents: 5590,
        date: date,
        recurrence: RecurrenceKind.subscription,
      );

      // Act
      final accepts = strategy.canSave(submissionOf(draft));

      // Assert
      expect(accepts, isTrue);
    });

    test('recusa lançamento avulso', () {
      // Arrange
      final strategy = RecurringEntryStrategy(FakeRecurrenceRepository());

      // Act
      final accepts = strategy.canSave(submissionOf(EntryDraft(amountCents: 100, date: date)));

      // Assert
      expect(accepts, isFalse);
    });

    test('parcelado divide o total e joga o resto na primeira parcela', () {
      // Arrange
      final draft = EntryDraft(
        amountCents: 10000,
        date: date,
        recurrence: RecurrenceKind.installment,
      );

      // Act
      final recurrence = RecurringEntryStrategy.recurrenceOf(submissionOf(draft, installments: 3));

      // Assert
      expect(recurrence.amountCents, 3333);
      expect(recurrence.firstAmountCents, 3334);
      expect(recurrence.totalInstallments, 3);
      expect(recurrence.totalCents, 10000);
    });

    test('assinatura guarda o valor mensal sem parcelas', () {
      // Arrange
      final draft = EntryDraft(
        amountCents: 5590,
        date: date,
        recurrence: RecurrenceKind.subscription,
      );

      // Act
      final recurrence = RecurringEntryStrategy.recurrenceOf(
        submissionOf(draft, billingDay: 12, description: 'Netflix'),
      );

      // Assert
      expect(recurrence.amountCents, 5590);
      expect(recurrence.totalInstallments, isNull);
      expect(recurrence.billingDay, 12);
      expect(recurrence.description, 'Netflix');
    });

    test('salvar cria a recorrência e lança o que já venceu', () async {
      // Arrange
      final recurrences = FakeRecurrenceRepository();
      final strategy = RecurringEntryStrategy(recurrences);
      final draft = EntryDraft(
        amountCents: 5590,
        date: date,
        recurrence: RecurrenceKind.subscription,
      );

      // Act
      await strategy.save(submissionOf(draft));

      // Assert
      expect(recurrences.recurrences, hasLength(1));
      expect(recurrences.materializedOn, [DateTime(2026, 12, 21)]);
    });
  });
}
