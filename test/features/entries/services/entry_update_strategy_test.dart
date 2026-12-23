import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/services/entry_update_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_entry_repository.dart';
import '../../../support/submissions.dart';
import '../../../support/test_data.dart';

void main() {
  final date = DateTime(2026, 12, 21);

  group('EntryUpdateStrategy', () {
    test('aceita só a edição de um lançamento', () {
      // Arrange
      final strategy = EntryUpdateStrategy(FakeEntryRepository());

      // Act
      final editing = strategy.canSave(
        submissionOf(EntryDraft(amountCents: 100, date: date, editingEntryId: 1)),
      );
      final creating = strategy.canSave(submissionOf(EntryDraft(amountCents: 100, date: date)));

      // Assert
      expect(editing, isTrue);
      expect(creating, isFalse);
    });

    test('atualiza o valor e preserva o vínculo com o custo fixo', () async {
      // Arrange
      final entries = FakeEntryRepository([
        TestData.entry(
          id: 9,
          amountCents: 5590,
          date: date,
          source: EntrySource.recurrence,
          recurrenceId: 4,
        ),
      ]);
      final strategy = EntryUpdateStrategy(entries);

      // Act
      await strategy.save(
        submissionOf(EntryDraft(amountCents: 6000, date: date, editingEntryId: 9)),
      );

      // Assert
      final entry = entries.entries.single;
      expect(entry.amountCents, 6000);
      expect(entry.recurrenceId, 4);
      expect(entry.source, EntrySource.recurrence);
    });
  });
}
