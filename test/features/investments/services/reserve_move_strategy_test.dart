import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/investments/services/reserve_move_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_reserve_repository.dart';
import '../../../support/submissions.dart';

EntryDraft _reserveDraft(ReserveMove move, int cents) => EntryDraft(
  action: DraftAction.reserve,
  reserveMove: move,
  amountCents: cents,
  date: DateTime(2026, 12, 21),
  source: EntrySource.voice,
);

void main() {
  group('ReserveMoveStrategy', () {
    test('aceita só movimentos da reserva', () {
      // Arrange
      final strategy = ReserveMoveStrategy(FakeReserveRepository());

      // Act
      final reserve = strategy.canSave(submissionOf(_reserveDraft(ReserveMove.deposit, 100)));
      final entry = strategy.canSave(submissionOf(EntryDraft(amountCents: 100)));

      // Assert
      expect(reserve, isTrue);
      expect(entry, isFalse);
    });

    final expected = {
      ReserveMove.deposit: (50000, 50000),
      ReserveMove.withdraw: (20000, -20000),
      ReserveMove.adjust: (80000, 80000),
    };

    for (final MapEntry(key: move, value: (cents, total)) in expected.entries) {
      test('${move.name} de $cents deixa a reserva em $total', () async {
        // Arrange
        final reserve = FakeReserveRepository();
        final strategy = ReserveMoveStrategy(reserve);

        // Act
        await strategy.save(submissionOf(_reserveDraft(move, cents)));

        // Assert
        expect(await reserve.total(), total);
        expect(reserve.movements.single.byVoice, isTrue);
      });
    }
  });
}
