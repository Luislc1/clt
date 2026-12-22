import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/entry_form_controller.dart';
import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../../models/enums.dart';
import '../../models/reserve_movement.dart';
import '../widgets/category_icon.dart';
import '../widgets/ui.dart';
import 'entry_pickers.dart';

/// "Entendi assim": o card que sobe de baixo com o que a IA entendeu (RF-03). Valor grande,
/// e uma linha por item: produto, lugar, categoria, data e pagamento. Tocar corrige ali mesmo.
/// Também serve para a reserva (guardar, retirar, corrigir) e para cancelar um custo fixo.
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

  /// Só na voz: "Falar de novo" no lugar de "Cancelar".
  final VoidCallback? onRecordAgain;

  /// O tracinho de arrastar no topo.
  final bool showHandle;

  /// Ocupa toda a altura recebida: os campos rolam e o aviso e os botões ficam
  /// presos embaixo (tela "Entendi assim" depois da fala).
  final bool fill;

  /// Arrastar o topo do card (tracinho e título). Só com [fill]: quem mostra o card
  /// move a folha junto com o dedo e decide se fecha.
  final GestureDragUpdateCallback? onHandleDragUpdate;
  final GestureDragEndCallback? onHandleDragEnd;

  /// Abre o card numa folha. Ao salvar, recarrega a tela inicial e mostra o aviso.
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

  /// Saldo atualizado na tela inicial e o aviso do que foi feito.
  static void notifySaved(BuildContext context, EntryDraft draft) {
    context.read<HomeController>().load();
    final message = switch (draft) {
      EntryDraft(action: DraftAction.cancelFixed) => 'Custo fixo cancelado',
      EntryDraft(action: DraftAction.reserve, reserveMove: ReserveMove.withdraw) =>
        'Retirado da reserva',
      EntryDraft(action: DraftAction.reserve, reserveMove: ReserveMove.adjust) =>
        'Reserva atualizada',
      EntryDraft(action: DraftAction.reserve) => 'Guardado na reserva',
      EntryDraft(editingEntryId: != null) => 'Lançamento atualizado',
      EntryDraft(type: EntryType.income, categorySlug: EntryFormController.salarySlug) =>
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
      entries: c.read(),
      recurrences: c.read(),
      salaries: c.read(),
      reserve: c.read(),
    )..init(),
    child: _Card(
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

class _Card extends StatelessWidget {
  const _Card({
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
          _CancelFixedBody(controller: c)
        else if (c.isReserve)
          _ReserveBody(controller: c)
        else
          _EntryBody(controller: c),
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
      // Sobe junto com o teclado ao digitar.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: fill
            ? Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // O topo fica parado e é onde se arrasta para baixo para fechar.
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

  /// Aviso de parcelas/mensalidade ou de salário, logo acima dos botões.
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

  /// "Confirmar", ou o que falta ("Falta o valor") quando desativado.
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

/// "✓ Tudo preenchido" ou "Falta a categoria".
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

class _EntryBody extends StatelessWidget {
  const _EntryBody({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.draft;
    final selected = c.selectedCategory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AmountHeader(controller: c),
        if (d.recurrence == RecurrenceKind.installment && c.installmentPreview != null) ...[
          const SizedBox(height: 12),
          _InstallmentLine(controller: c),
        ],
        const SizedBox(height: 10),
        _TextRow(
          label: 'Produto',
          value: d.description,
          hint: 'O que foi',
          onChanged: c.setDescription,
        ),
        _TextRow(label: 'Lugar', value: d.place, hint: 'Loja, site ou app', onChanged: c.setPlace),
        _Row(
          label: 'Categoria',
          onTap: () => showCategoryPicker(context, c),
          child: selected == null
              ? const _Missing('Escolher')
              : CategoryChip(label: c.categoryLabel!, icon: selected.icon, slug: selected.slug),
        ),
        _Row(
          label: 'Data',
          onTap: () => pickEntryDate(context, c),
          error: c.errors[EntryField.date],
          note: c.dateWarning,
          child: d.date == null
              ? const _Missing('Escolher')
              : Text(Dates.friendlyDay(d.date!), style: _valueStyle(context)),
        ),
        if (c.showPayment)
          _Row(
            label: 'Pagamento',
            onTap: () => showPaymentPicker(context, c),
            child: Text(paymentSummary(c), style: _valueStyle(context)),
          ),
      ],
    );
  }
}

TextStyle _valueStyle(BuildContext context) =>
    AppText.bodyL.copyWith(color: context.palette.textPrimary, fontWeight: FontWeight.w600);

/// "3x de R$ 66,67  ● dez — ○ jan — ○ fev".
class _InstallmentLine extends StatelessWidget {
  const _InstallmentLine({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final p = context.palette;
    final tone = p.tone(c.selectedCategory?.slug ?? 'transporte');
    final months = installmentMonths(c);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: tone.tint, borderRadius: BorderRadius.circular(10)),
          child: Text(
            '${c.installments}x de ${Money.format(c.installmentPreview!.$1)}',
            style: AppText.bodyM.copyWith(color: tone.icon, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                for (var i = 0; i < months.length; i++) ...[
                  if (i > 0)
                    Container(
                      width: 12,
                      height: 1.5,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      color: tone.tint,
                    ),
                  if (months[i] != '…')
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == 0 ? tone.strong : Colors.transparent,
                        border: Border.all(color: tone.strong, width: 1.6),
                      ),
                    ),
                  Text(months[i], style: AppText.bodyS.copyWith(color: p.textSecondary)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// O valor grande: "R$ 200,00 despesa". Toque para corrigir (vira campo ali mesmo).
class _AmountHeader extends StatefulWidget {
  const _AmountHeader({required this.controller});
  final EntryFormController controller;

  @override
  State<_AmountHeader> createState() => _AmountHeaderState();
}

class _AmountHeaderState extends State<_AmountHeader> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late bool _editing;

  @override
  void initState() {
    super.initState();
    // Sem valor (a IA não entendeu): já abre digitando.
    _editing = widget.controller.draft.amountCents == null;
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing && widget.controller.draft.amountCents != null) {
        setState(() => _editing = false);
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEditing() {
    final cents = widget.controller.draft.amountCents;
    _text.text = cents == null ? '' : Money.formatPlain(cents);
    _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final p = context.palette;
    final isExpense = d.type == EntryType.expense;
    final color = c.isReserve ? p.textPrimary : (isExpense ? p.expense : p.income);
    final style = AppText.moneyHero.copyWith(fontSize: 38, color: color, letterSpacing: 0);
    final caption = c.isReserve
        ? (c.reserveMove == ReserveMove.adjust ? 'total da reserva' : 'valor')
        : (d.recurrence == RecurrenceKind.installment
              ? 'total'
              : (isExpense ? 'despesa' : 'receita'));

    final Widget amount;
    if (_editing) {
      amount = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(r'R$ ', style: style),
          Flexible(
            child: IntrinsicWidth(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                style: style,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: '0,00',
                  hintStyle: style.copyWith(color: p.textMuted),
                ),
                onChanged: c.setAmountText,
                onSubmitted: (_) => _focus.unfocus(),
              ),
            ),
          ),
        ],
      );
    } else {
      amount = Semantics(
        button: true,
        hint: 'Toque para corrigir o valor',
        child: GestureDetector(
          onTap: _startEditing,
          child: Text(Money.format(d.amountCents ?? 0), style: style),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: amount),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(caption, style: AppText.bodyM.copyWith(color: p.textSecondary)),
        ),
      ],
    );
  }
}

/// Linha do card: rótulo à esquerda, valor no meio, seta ou lápis à direita.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.child,
    this.onTap,
    this.trailing = Icons.chevron_right_rounded,
    this.error,
    this.note,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final IconData trailing;
  final String? error;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 43),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.divider)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 104,
                  child: Text(label, style: AppText.bodyM.copyWith(color: p.textSecondary)),
                ),
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: child),
                ),
                const SizedBox(width: 8),
                Icon(trailing, size: 18, color: p.textMuted),
              ],
            ),
            if (error != null || note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 104),
                child: Text(
                  error ?? note!,
                  style: AppText.bodyS.copyWith(color: error != null ? p.alertText : p.accentText),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Produto e Lugar: tocar no lápis vira campo de texto na própria linha. Opcionais.
class _TextRow extends StatefulWidget {
  const _TextRow({
    required this.label,
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<_TextRow> createState() => _TextRowState();
}

class _TextRowState extends State<_TextRow> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) setState(() => _editing = false);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _edit() {
    _text.text = widget.value ?? '';
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = widget.value;
    return _Row(
      label: widget.label,
      onTap: _editing ? null : _edit,
      trailing: Icons.edit_outlined,
      child: _editing
          ? TextField(
              controller: _text,
              focusNode: _focus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              style: _valueStyle(context),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: widget.hint,
              ),
              onChanged: widget.onChanged,
              onSubmitted: (_) => _focus.unfocus(),
            )
          : Text(
              value ?? 'Opcional',
              style: value == null
                  ? AppText.bodyL.copyWith(color: p.textMuted)
                  : _valueStyle(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
    );
  }
}

/// Item que a IA não preencheu: em âmbar ("Escolher").
class _Missing extends StatelessWidget {
  const _Missing(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppText.bodyL.copyWith(color: context.palette.alertText, fontWeight: FontWeight.w600),
  );
}

/// Cancelar custo fixo por voz. Achou pelo nome: mostra só ele, com "Escolher outro".
/// Não achou: mostra a lista para tocar no certo.
class _CancelFixedBody extends StatefulWidget {
  const _CancelFixedBody({required this.controller});
  final EntryFormController controller;

  @override
  State<_CancelFixedBody> createState() => _CancelFixedBodyState();
}

class _CancelFixedBodyState extends State<_CancelFixedBody> {
  late bool _showAll = widget.controller.selectedFixed == null;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = context.palette;
    if (c.fixedOptions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Você não tem custos fixos ativos para cancelar.',
          style: context.text.bodyM.copyWith(color: p.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    final notFound = c.selectedFixed == null && c.draft.fixedName != null;
    final shown = _showAll ? c.fixedOptions : [c.selectedFixed!];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notFound)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Não achei “${c.draft.fixedName}”. Toque no que quer cancelar:',
              style: context.text.bodyM.copyWith(color: p.alertText),
            ),
          ),
        ConstrainedBox(
          // Com muitos fixos, a lista rola dentro do card.
          constraints: const BoxConstraints(maxHeight: 320),
          child: ListView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: shown.length,
            itemBuilder: (_, i) {
              final r = shown[i];
              final selected = r.id == c.draft.recurrenceId;
              return InkWell(
                onTap: () => c.selectFixed(r.id!),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.divider)),
                  ),
                  child: Row(
                    children: [
                      CategoryIcon(icon: r.categoryIcon, slug: r.categorySlug, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.description,
                              style: _valueStyle(context),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${r.kind.label} · ${Money.format(r.amountCents)} todo dia ${r.billingDay}',
                              style: context.text.bodyM.copyWith(color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: selected ? p.ink : p.textMuted,
                        semanticLabel: selected ? 'Selecionado' : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (!_showAll && c.fixedOptions.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: LinkText(
              'Não é esse? Escolher outro',
              onTap: () => setState(() => _showAll = true),
            ),
          ),
        const SizedBox(height: 12),
        const InfoBox(
          icon: Icons.event_busy_outlined,
          child: Text(
            'Para de lançar a partir do mês que vem. O que já foi lançado continua no histórico.',
          ),
        ),
      ],
    );
  }
}

/// Reserva de emergência: guardar, retirar ou corrigir o total. Só valor (e data).
class _ReserveBody extends StatelessWidget {
  const _ReserveBody({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final move = c.reserveMove;
    final note = switch (move) {
      ReserveMove.deposit => 'Sai do saldo do mês e entra na reserva.',
      ReserveMove.withdraw => 'Sai da reserva e volta para o saldo do mês.',
      ReserveMove.adjust =>
        'A reserva passa a ter esse total (hoje: ${Money.format(c.reserveTotalCents)}). '
            'O saldo do mês não muda.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillSegmented<ReserveMove>(
          options: const [
            (ReserveMove.deposit, 'Guardar'),
            (ReserveMove.withdraw, 'Retirar'),
            (ReserveMove.adjust, 'Corrigir'),
          ],
          selected: move,
          onChanged: c.setReserveMove,
        ),
        const SizedBox(height: 18),
        _AmountHeader(controller: c),
        const SizedBox(height: 6),
        if (move != ReserveMove.adjust)
          _Row(
            label: 'Data',
            onTap: () => pickEntryDate(context, c),
            error: c.errors[EntryField.date],
            child: Text(
              Dates.friendlyDay(c.draft.date ?? Dates.today()),
              style: _valueStyle(context),
            ),
          ),
        const SizedBox(height: 16),
        InfoBox(icon: Icons.savings_outlined, iconColor: context.palette.income, child: Text(note)),
      ],
    );
  }
}
