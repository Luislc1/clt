import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/views/confirm_entry_sheet.dart';
import 'package:clt/features/entries/views/widgets/manual_entry_form.dart';

class ManualEntryView extends StatelessWidget {
  const ManualEntryView({super.key, required this.draft});

  final EntryDraft draft;

  static Future<bool> open(BuildContext context, EntryDraft draft) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => ManualEntryView(draft: draft)),
    );
    if (saved == true && context.mounted) ConfirmEntrySheet.notifySaved(context, draft);
    return saved == true;
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => EntryFormController(
      draft: draft,
      categories: c.read(),
      reserve: c.read(),
      recurrences: c.read(),
      saver: c.read(),
    )..init(),
    child: const ManualEntryForm(),
  );
}
