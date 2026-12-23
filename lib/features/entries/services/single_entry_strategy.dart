import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';

class SingleEntryStrategy implements DraftSaveStrategy {
  const SingleEntryStrategy(this._entries);

  final EntryRepository _entries;

  @override
  bool canSave(DraftSubmission submission) =>
      submission.draft.action == DraftAction.entry &&
      !submission.isEditing &&
      !submission.draft.recurrence.isRecurring;

  @override
  Future<void> save(DraftSubmission submission) => _entries.insert(submission.toEntry());
}
