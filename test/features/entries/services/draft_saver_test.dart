import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_saver.dart';
import 'package:clt/features/entries/services/draft_submission.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/data_change_spy.dart';
import '../../../support/submissions.dart';

class _Strategy implements DraftSaveStrategy {
  _Strategy({required this.accepts});

  final bool accepts;
  final saved = <DraftSubmission>[];

  @override
  bool canSave(DraftSubmission submission) => accepts;

  @override
  Future<void> save(DraftSubmission submission) async => saved.add(submission);
}

void main() {
  final submission = submissionOf(EntryDraft(amountCents: 100, date: DateTime(2026, 12, 21)));

  group('DraftSaver', () {
    test('usa a primeira estratégia que aceita o rascunho', () async {
      // Arrange
      final refuses = _Strategy(accepts: false);
      final first = _Strategy(accepts: true);
      final second = _Strategy(accepts: true);
      final saver = DraftSaver([refuses, first, second], DataChangeSpy());

      // Act
      await saver.save(submission);

      // Assert
      expect(refuses.saved, isEmpty);
      expect(first.saved, [submission]);
      expect(second.saved, isEmpty);
    });

    test('avisa que os dados mudaram depois de salvar', () async {
      // Arrange
      final changes = DataChangeSpy();
      final saver = DraftSaver([_Strategy(accepts: true)], changes);

      // Act
      await saver.save(submission);

      // Assert
      expect(changes.count, 1);
    });

    test('sem estratégia para o rascunho é um erro de configuração', () async {
      // Arrange
      final changes = DataChangeSpy();
      final saver = DraftSaver([_Strategy(accepts: false)], changes);

      // Act
      final result = saver.save(submission);

      // Assert
      await expectLater(result, throwsStateError);
      expect(changes.count, 0);
    });
  });
}
