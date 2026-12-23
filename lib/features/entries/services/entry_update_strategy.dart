import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';

class EntryUpdateStrategy implements DraftSaveStrategy {
  const EntryUpdateStrategy(this._entries);

  final EntryRepository _entries;

  @override
  bool canSave(DraftSubmission submission) =>
      submission.draft.action == DraftAction.entry && submission.isEditing;

  @override
  Future<void> save(DraftSubmission submission) async {
    final current = await _entries.byId(submission.draft.editingEntryId!);
    await _entries.update(submission.toEntry(existing: current));
  }
}
