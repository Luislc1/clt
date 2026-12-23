import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/recurrences/services/cancel_fixed_cost_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_recurrence_repository.dart';
import '../../../support/submissions.dart';
import '../../../support/test_data.dart';

void main() {
  final draft = EntryDraft(action: DraftAction.cancelFixed, fixedName: 'Netflix');

  group('CancelFixedCostStrategy', () {
    test('só aceita quando um custo fixo foi escolhido', () {
      // Arrange
      final strategy = CancelFixedCostStrategy(FakeRecurrenceRepository());

      // Act
      final chosen = strategy.canSave(submissionOf(draft, fixedCostId: 1));
      final notChosen = strategy.canSave(submissionOf(draft));

      // Assert
      expect(chosen, isTrue);
      expect(notChosen, isFalse);
    });

    test('cancela no fim do mês atual', () async {
      // Arrange
      final recurrences = FakeRecurrenceRepository([TestData.recurrence(id: 1)]);
      final strategy = CancelFixedCostStrategy(recurrences);

      // Act
      await strategy.save(submissionOf(draft, fixedCostId: 1));

      // Assert
      expect(recurrences.byId(1).endDate, DateTime(2026, 12, 31));
    });
  });
}
