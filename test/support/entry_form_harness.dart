import 'package:clt/app/app_dependencies.dart';
import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/services/draft_saver.dart';

import 'fakes/data_change_spy.dart';
import 'fakes/fake_category_repository.dart';
import 'fakes/fake_entry_repository.dart';
import 'fakes/fake_recurrence_repository.dart';
import 'fakes/fake_reserve_repository.dart';
import 'fakes/fake_salary_repository.dart';

class EntryFormHarness {
  final entries = FakeEntryRepository();
  final recurrences = FakeRecurrenceRepository();
  final reserve = FakeReserveRepository();
  final salaries = FakeSalaryRepository();
  final changes = DataChangeSpy();
  final categories = const FakeCategoryRepository();

  DraftSaver get saver => AppDependencies.draftSaver(
    entries: entries,
    recurrences: recurrences,
    reserve: reserve,
    salaries: salaries,
    changes: changes,
  );

  EntryFormController controllerFor(EntryDraft draft) => EntryFormController(
    draft: draft,
    categories: categories,
    reserve: reserve,
    recurrences: recurrences,
    saver: saver,
  );

  Future<EntryFormController> openForm(EntryDraft draft) async {
    final controller = controllerFor(draft);
    await controller.init();
    return controller;
  }
}
