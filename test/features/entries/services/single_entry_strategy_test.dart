import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/services/single_entry_strategy.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_entry_repository.dart';
import '../../../support/submissions.dart';

void main() {
  final date = DateTime(2026, 12, 21);

  group('SingleEntryStrategy', () {
    test('aceita lançamento novo e avulso', () {
      // Arrange
      final strategy = SingleEntryStrategy(FakeEntryRepository());

      // Act
      final accepts = strategy.canSave(submissionOf(EntryDraft(amountCents: 100, date: date)));

      // Assert
      expect(accepts, isTrue);
    });

    final refused = {
      'edição': EntryDraft(amountCents: 100, date: date, editingEntryId: 1),
      'recorrência': EntryDraft(
        amountCents: 100,
        date: date,
        recurrence: RecurrenceKind.subscription,
      ),
      'reserva': EntryDraft(amountCents: 100, date: date, action: DraftAction.reserve),
    };

    for (final MapEntry(key: name, value: draft) in refused.entries) {
      test('recusa $name', () {
        // Arrange
        final strategy = SingleEntryStrategy(FakeEntryRepository());

        // Act
        final accepts = strategy.canSave(submissionOf(draft));

        // Assert
        expect(accepts, isFalse);
      });
    }

    test('grava o lançamento com a categoria e a descrição escolhidas', () async {
      // Arrange
      final entries = FakeEntryRepository();
      final strategy = SingleEntryStrategy(entries);
      final submission = submissionOf(
        EntryDraft(amountCents: 4500, date: date),
        description: 'Feira',
      );

      // Act
      await strategy.save(submission);

      // Assert
      final entry = entries.entries.single;
      expect(entry.amountCents, 4500);
      expect(entry.description, 'Feira');
      expect(entry.categoryId, submission.category!.id);
    });
  });
}
