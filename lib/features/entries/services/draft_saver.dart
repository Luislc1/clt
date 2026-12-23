import 'package:clt/core/events/data_changes.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';

class DraftSaver {
  const DraftSaver(this._strategies, this._changes);

  final List<DraftSaveStrategy> _strategies;
  final DataChangeNotifier _changes;

  Future<void> save(DraftSubmission submission) async {
    final strategy = _strategies.where((s) => s.canSave(submission)).firstOrNull;
    if (strategy == null) {
      throw StateError('Nenhuma estratégia salva o rascunho ${submission.draft.action.name}');
    }
    await strategy.save(submission);
    _changes.dataChanged();
  }
}
