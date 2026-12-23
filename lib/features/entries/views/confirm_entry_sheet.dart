import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/views/widgets/confirm_entry_card.dart';

class ConfirmEntrySheet extends StatelessWidget {
  const ConfirmEntrySheet({
    super.key,
    required this.draft,
    required this.onSaved,
    required this.onClose,
    this.onRecordAgain,
    this.showHandle = true,
    this.fill = false,
    this.onHandleDragUpdate,
    this.onHandleDragEnd,
  });

  final EntryDraft draft;
  final VoidCallback onSaved;
  final VoidCallback onClose;

  final VoidCallback? onRecordAgain;

  final bool showHandle;

  final bool fill;

  final GestureDragUpdateCallback? onHandleDragUpdate;
  final GestureDragEndCallback? onHandleDragEnd;

  static Future<bool> show(BuildContext context, EntryDraft draft) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => ConfirmEntrySheet(
        draft: draft,
        onSaved: () => Navigator.of(sheet).pop(true),
        onClose: () => Navigator.of(sheet).pop(false),
      ),
    );
    if (saved == true && context.mounted) notifySaved(context, draft);
    return saved == true;
  }

  static void notifySaved(BuildContext context, EntryDraft draft) {
    final message = switch (draft) {
      EntryDraft(action: DraftAction.cancelFixed) => 'Custo fixo cancelado',
      EntryDraft(action: DraftAction.reserve, reserveMove: ReserveMove.withdraw) =>
        'Retirado da reserva',
      EntryDraft(action: DraftAction.reserve, reserveMove: ReserveMove.adjust) =>
        'Reserva atualizada',
      EntryDraft(action: DraftAction.reserve) => 'Guardado na reserva',
      EntryDraft(editingEntryId: != null) => 'Lançamento atualizado',
      EntryDraft(type: EntryType.income, categorySlug: EntryCategory.salary) =>
        'Salário atualizado',
      EntryDraft(source: EntrySource.voice) => 'Falou, tá anotado.',
      _ => 'Lançado',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
    child: ConfirmEntryCard(
      onSaved: onSaved,
      onClose: onClose,
      onRecordAgain: onRecordAgain,
      showHandle: showHandle,
      fill: fill,
      onHandleDragUpdate: onHandleDragUpdate,
      onHandleDragEnd: onHandleDragEnd,
    ),
  );
}
