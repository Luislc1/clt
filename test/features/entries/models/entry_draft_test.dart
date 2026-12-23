import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  final today = DateTime(2026, 12, 22);

  group('EntryDraft', () {
    test('rascunho manual começa na data de hoje', () {
      // Arrange
      final date = today;

      // Act
      final draft = EntryDraft.manual(date);

      // Assert
      expect(draft.date, today);
      expect(draft.source, EntrySource.manual);
      expect(draft.action, DraftAction.entry);
    });

    test('rascunho da reserva já vem com o movimento escolhido', () {
      // Arrange
      const move = ReserveMove.withdraw;

      // Act
      final draft = EntryDraft.reserve(move, today);

      // Assert
      expect(draft.action, DraftAction.reserve);
      expect(draft.reserveMove, ReserveMove.withdraw);
    });

    test('editar um lançamento copia os dados e guarda o id', () {
      // Arrange
      final entry = TestData.entry(id: 7, amountCents: 4500, description: 'Feira', date: today);

      // Act
      final draft = EntryDraft.fromEntry(entry);

      // Assert
      expect(draft.editingEntryId, 7);
      expect(draft.amountCents, 4500);
      expect(draft.description, 'Feira');
      expect(draft.categoryId, TestData.market.id);
    });
  });
}
