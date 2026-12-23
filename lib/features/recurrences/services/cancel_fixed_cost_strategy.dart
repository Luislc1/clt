import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';

class CancelFixedCostStrategy implements DraftSaveStrategy {
  const CancelFixedCostStrategy(this._recurrences);

  final RecurrenceRepository _recurrences;

  @override
  bool canSave(DraftSubmission submission) =>
      submission.draft.action == DraftAction.cancelFixed && submission.fixedCostId != null;

  @override
  Future<void> save(DraftSubmission submission) =>
      _recurrences.cancel(submission.fixedCostId!, submission.today);
}
