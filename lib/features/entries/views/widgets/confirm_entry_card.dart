import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/entries/views/widgets/entry_body.dart';
import 'package:clt/features/entries/views/widgets/cancel_fixed_body.dart';
import 'package:clt/features/entries/views/widgets/reserve_body.dart';
import 'package:clt/features/entries/views/entry_texts.dart';

class ConfirmEntryCard extends StatelessWidget {
  const ConfirmEntryCard({
    super.key,
    required this.onSaved,
    required this.onClose,
    required this.showHandle,
    required this.fill,
    this.onRecordAgain,
    this.onHandleDragUpdate,
    this.onHandleDragEnd,
  });

  final VoidCallback onSaved;
  final VoidCallback onClose;
  final VoidCallback? onRecordAgain;
  final bool showHandle;
  final bool fill;
  final GestureDragUpdateCallback? onHandleDragUpdate;
  final GestureDragEndCallback? onHandleDragEnd;

  Future<void> _confirm(BuildContext context, EntryFormController c) async {
    FocusScope.of(context).unfocus();
    if (await c.confirm()) onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EntryFormController>();
    final p = context.palette;
    final title = c.isReserve
        ? 'Reserva de emergência'
        : c.isCancelFixed
        ? 'Cancelar custo fixo?'
        : c.fromVoice
        ? 'Entendi assim'
        : 'Confira o lançamento';

    final note = c.loading || c.isCancelFixed || c.isReserve ? null : _entryNote(context, c);
    final header = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHandle)
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(3)),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Text(title, style: context.text.title)),
            if (!c.loading && !c.isCancelFixed && !c.isReserve) _StatusPill(controller: c),
          ],
        ),
      ],
    );
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        if (c.loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (c.isCancelFixed)
          CancelFixedBody(controller: c)
        else if (c.isReserve)
          ReserveBody(controller: c)
        else
          EntryBody(controller: c),
        if (c.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              c.errorMessage!,
              style: context.text.bodyS.copyWith(color: p.alertText),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
    final actions = Row(
      children: [
        Expanded(
          flex: 4,
          child: onRecordAgain != null
              ? OutlinedButton.icon(
                  onPressed: c.saving ? null : onRecordAgain,
                  icon: const Icon(Icons.mic_none_rounded),
                  label: const FittedBox(child: Text('Falar de novo')),
                )
              : OutlinedButton(
                  onPressed: c.saving ? null : onClose,
                  child: Text(c.isCancelFixed ? 'Voltar' : 'Cancelar'),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: FilledButton(
            onPressed: c.canConfirm ? () => _confirm(context, c) : null,
            child: c.saving
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                  )
                : FittedBox(child: Text(_confirmLabel(c))),
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: fill
            ? Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: onHandleDragUpdate,
                      onVerticalDragEnd: onHandleDragEnd,
                      child: Padding(padding: const EdgeInsets.only(top: 10), child: header),
                    ),
                    Expanded(child: SingleChildScrollView(child: body)),
                    const SizedBox(height: 12),
                    if (note != null) ...[note, const SizedBox(height: 16)],
                    actions,
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    body,
                    if (note != null) ...[const SizedBox(height: 18), note],
                    const SizedBox(height: 16),
                    actions,
                  ],
                ),
              ),
      ),
    );
  }

  static Widget? _entryNote(BuildContext context, EntryFormController c) {
    final p = context.palette;
    final sentence = recurrenceSentence(c);
    if (sentence != null) {
      return InfoBox(
        icon: Icons.repeat_rounded,
        iconColor: p.tone('transporte').strong,
        child: Text(sentence),
      );
    }
    if (c.isSalary) {
      return InfoBox(
        icon: Icons.payments_outlined,
        iconColor: p.income,
        child: Text(
          'Vira o salário de ${Dates.monthName(c.draft.date ?? Dates.today())} '
          'e substitui o valor informado antes.',
        ),
      );
    }
    return null;
  }

  static String _confirmLabel(EntryFormController c) {
    if (c.isCancelFixed) return 'Sim, cancelar';
    if (!c.loading && c.missingReason != null) return c.missingReason!;
    if (c.isReserve) {
      return switch (c.reserveMove) {
        ReserveMove.deposit => 'Guardar',
        ReserveMove.withdraw => 'Retirar',
        ReserveMove.adjust => 'Atualizar',
      };
    }
    return 'Confirmar';
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final missing = controller.missingReason;
    return missing == null
        ? StatusPill(
            text: 'Tudo preenchido',
            icon: Icons.check_rounded,
            background: p.successFill,
            foreground: p.successText,
          )
        : StatusPill(
            text: missing,
            icon: Icons.error_outline_rounded,
            background: p.alertFill,
            foreground: p.alertText,
          );
  }
}
