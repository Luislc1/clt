import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/investments/models/reserve_move.dart';

class ReserveMoveStrategy implements DraftSaveStrategy {
  const ReserveMoveStrategy(this._reserve);

  final ReserveRepository _reserve;

  @override
  bool canSave(DraftSubmission submission) => submission.draft.action == DraftAction.reserve;

  @override
  Future<void> save(DraftSubmission submission) {
    final draft = submission.draft;
    final cents = draft.amountCents!;
    final date = draft.date!;
    final byVoice = submission.fromVoice;
    return switch (draft.reserveMove ?? ReserveMove.deposit) {
      ReserveMove.deposit => _reserve.deposit(cents, date, byVoice: byVoice),
      ReserveMove.withdraw => _reserve.withdraw(cents, date, byVoice: byVoice),
      ReserveMove.adjust => _reserve.setTotal(cents, date, byVoice: byVoice),
    };
  }
}
