import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';
import 'package:clt/features/salary/data/salary_repository.dart';

class SalaryEntryStrategy implements DraftSaveStrategy {
  const SalaryEntryStrategy(this._salaries);

  final SalaryRepository _salaries;

  @override
  bool canSave(DraftSubmission submission) =>
      submission.draft.action == DraftAction.entry &&
      !submission.isEditing &&
      submission.draft.type == EntryType.income &&
      submission.category?.slug == EntryCategory.salary;

  @override
  Future<void> save(DraftSubmission submission) =>
      _salaries.set(submission.draft.date!, submission.draft.amountCents!);
}
