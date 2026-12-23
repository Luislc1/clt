import 'package:clt/features/entries/services/draft_submission.dart';

abstract interface class DraftSaveStrategy {
  bool canSave(DraftSubmission submission);

  Future<void> save(DraftSubmission submission);
}
