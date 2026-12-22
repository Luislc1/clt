import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/entry_form_controller.dart';
import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/category.dart';
import '../../models/entry_draft.dart';
import '../../models/enums.dart';
import '../../models/reserve_movement.dart';
import '../widgets/category_icon.dart';

/// Card que sobe de baixo: valor, categoria e data, e mais nada (RF-03, RF-07, RF-09).
/// Tocar num item corrige ali mesmo. Usado na voz (dentro da folha de gravação),
/// no "+" e ao tocar num lançamento.
class ConfirmEntrySheet extends StatelessWidget {
  const ConfirmEntrySheet({
    super.key,
    required this.draft,
    required this.onSaved,
    required this.onClose,
    this.onRecordAgain,
  });

  final EntryDraft draft;
  final VoidCallback onSaved;
  final VoidCallback onClose;

  /// Só na voz: "Gravar de novo" no lugar de "Cancelar".
  final VoidCallback? onRecordAgain;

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
    child: _Card(onSaved: onSaved, onClose: onClose, onRecordAgain: onRecordAgain),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.onSaved, required this.onClose, this.onRecordAgain});

  final VoidCallback onSaved;
  final VoidCallback onClose;
  final VoidCallback? onRecordAgain;

  Future<void> _confirm(BuildContext context, EntryFormController c) async {
    FocusScope.of(context).unfocus();
    if (await c.confirm()) onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EntryFormController>();
    final d = c.draft;
    final title = c.isReserve
        ? 'Reserva de emergência'
        : c.isCancelFixed
        ? 'Cancelar custo fixo?'
        : c.isEditing
        ? 'Editar lançamento'
        : (c.fromVoice ? 'Os dados estão certos?' : 'Novo lançamento');

    return Padding(
      // Sobe junto com o teclado ao digitar o valor.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: context.text.h3)),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: c.saving ? null : onClose,
                    icon: const Icon(Icons.close_rounded),
                    color: context.palette.textMuted,
                  ),
                ],
              ),
              if (d.transcript != null && !c.isEditing)
                Padding(
                  padding: const EdgeInsets.only(right: 40),
                  child: Text(
                    '“${d.transcript}”',
                    style: context.text.bodyS.copyWith(color: context.palette.textMuted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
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
              else ...[
                if (c.isManual) ...[
                  SegmentedButton<EntryType>(
                    segments: const [
                      ButtonSegment(value: EntryType.expense, label: Text('Despesa')),
                      ButtonSegment(value: EntryType.income, label: Text('Receita')),
                    ],
                    selected: {d.type},
                    onSelectionChanged: (s) => c.setType(s.first),
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 12),
                ],
                // Material (e não DecoratedBox) para o toque nas linhas aparecer.
                Material(
                  color: context.palette.surfaceRaised,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _AmountRow(controller: c),
                      const _Line(),
                      _CategoryRow(controller: c, key: ValueKey('cat-${d.type}')),
                      const _Line(),
                      _DateRow(controller: c),
                      if (c.showPayment) ...[const _Line(), _PaymentRow(controller: c)],
                    ],
                  ),
                ),
                // Parcelado já aparece na linha Pagamento.
                if (d.recurrence == RecurrenceKind.subscription ||
                    d.recurrence == RecurrenceKind.fixedBill)
                  _RecurrenceNote(controller: c),
                if (c.isSalary)
                  _Note(
                    icon: Icons.payments_rounded,
                    text:
                        'Vira o salário de ${Dates.monthLabel(d.date ?? Dates.today()).toLowerCase()}'
                        ' e substitui o valor informado antes.',
                  ),
                if (c.fromVoice)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Algo errado? Toque no item para corrigir.',
                      style: context.text.bodyS.copyWith(
                        color: context.palette.textMuted,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (c.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      c.errorMessage!,
                      style: context.text.bodyS.copyWith(color: context.palette.expense),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: c.saving ? null : (onRecordAgain ?? onClose),
                      child: Text(onRecordAgain != null ? 'Gravar de novo' : 'Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: c.canConfirm ? () => _confirm(context, c) : null,
                      child: c.saving
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.palette.onAccent,
                              ),
                            )
                          : Text(
                              c.isReserve
                                  ? _reserveButton(c)
                                  : c.isCancelFixed
                                  ? 'Sim, cancelar'
                                  : c.isEditing
                                  ? 'Salvar'
                                  : (c.fromVoice ? 'Sim, lançar' : 'Lançar'),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _reserveButton(EntryFormController c) {
  final verb = switch (c.reserveMove) {
    ReserveMove.deposit => 'guardar',
    ReserveMove.withdraw => 'retirar',
    ReserveMove.adjust => 'atualizar',
  };
  return c.fromVoice ? 'Sim, $verb' : verb[0].toUpperCase() + verb.substring(1);
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: 16,
    endIndent: 16,
    color: context.palette.glassBorder,
  );
}

/// Linha do card: rótulo à esquerda, valor à direita, mensagem embaixo.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.child,
    this.onTap,
    this.trailingIcon,
    this.error,
    this.note,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final IconData? trailingIcon;
  final String? error;
  final String? note;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                SizedBox(width: 84, child: Text(label, style: context.text.bodyS)),
                Expanded(
                  child: Align(alignment: Alignment.centerRight, child: child),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailingIcon, size: 18, color: context.palette.textMuted),
                ],
              ],
            ),
            if (error != null || note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  error ?? note!,
                  textAlign: TextAlign.right,
                  style: context.text.bodyS.copyWith(
                    fontSize: 12,
                    color: error != null ? context.palette.expense : context.palette.accentText,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Texto em ouro para campo vazio: "Toque para informar".
class _Missing extends StatelessWidget {
  const _Missing(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyM.copyWith(
      color: context.palette.accentText,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _AmountRow extends StatefulWidget {
  const _AmountRow({required this.controller});
  final EntryFormController controller;

  @override
  State<_AmountRow> createState() => _AmountRowState();
}

class _AmountRowState extends State<_AmountRow> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late bool _editing;

  @override
  void initState() {
    super.initState();
    // Sem valor (manual, ou a IA não entendeu): já abre digitando.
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
    final isExpense = d.type == EntryType.expense;
    // Reserva: valor sem sinal e sem cor de entrada/saída.
    final color = c.isReserve
        ? context.palette.textPrimary
        : (isExpense ? context.palette.expense : context.palette.income);
    final style = AppText.moneyM.copyWith(fontSize: 22, color: color);
    final label = c.isReserve && c.reserveMove == ReserveMove.adjust
        ? 'Total da reserva'
        : (d.recurrence == RecurrenceKind.installment ? 'Valor total' : 'Valor');
    final sign = c.isReserve ? '' : (isExpense ? '−' : '+');

    if (_editing) {
      return _Row(
        label: label,
        error: c.errors[EntryField.amount] != null && _text.text.isNotEmpty
            ? 'Valor inválido'
            : null,
        // "R$" colado no número: o campo tem a largura do que foi digitado.
        child: Row(
          mainAxisSize: MainAxisSize.min,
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
                  cursorColor: context.palette.accentText,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: '0,00',
                    hintStyle: style.copyWith(color: context.palette.textMuted),
                  ),
                  onChanged: c.setAmountText,
                  onSubmitted: (_) => _focus.unfocus(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final cents = d.amountCents;
    return _Row(
      label: label,
      onTap: _startEditing,
      trailingIcon: Icons.edit_rounded,
      error: c.errors[EntryField.amount],
      child: cents == null
          ? const _Missing('Toque para informar')
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('$sign${Money.format(cents)}', style: style),
            ),
    );
  }
}

class _CategoryRow extends StatefulWidget {
  const _CategoryRow({super.key, required this.controller});
  final EntryFormController controller;

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  // Sem categoria (manual ou troca de tipo): já abre a lista.
  late bool _open = widget.controller.selectedCategory == null;

  void _select(EntryCategory cat) {
    widget.controller.selectCategory(cat.slug);
    setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final selected = c.selectedCategory;
    return Column(
      children: [
        _Row(
          label: 'Categoria',
          onTap: () => setState(() => _open = !_open),
          trailingIcon: _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
          child: selected == null
              ? const _Missing('Escolher')
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      categoryIconData(selected.icon),
                      size: 18,
                      color: context.palette.accentText,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        c.categoryLabel!,
                        style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final cat in c.categories)
                          ChoiceChip(
                            avatar: Icon(
                              categoryIconData(cat.icon),
                              size: 16,
                              color: selected?.slug == cat.slug
                                  ? context.palette.onAccent
                                  : context.palette.accentText,
                            ),
                            label: Text(cat.name),
                            selected: selected?.slug == cat.slug,
                            onSelected: (_) => _select(cat),
                          ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.controller});
  final EntryFormController controller;

  Future<void> _pick(BuildContext context) async {
    final today = Dates.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.draft.date ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 2),
      helpText: 'Data do lançamento',
      cancelText: 'Cancelar',
      confirmText: 'OK',
    );
    if (picked != null) controller.setDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final date = controller.draft.date;
    return _Row(
      label: 'Data',
      onTap: () => _pick(context),
      trailingIcon: Icons.calendar_today_rounded,
      error: controller.errors[EntryField.date],
      note: controller.dateWarning,
      child: date == null
          ? const _Missing('Escolher')
          : Text(
              Dates.shortDay(date),
              style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
            ),
    );
  }
}

/// À vista (padrão) ou crédito em 1 a 48 vezes. Na voz, vira crédito se a pessoa falar.
class _PaymentRow extends StatefulWidget {
  const _PaymentRow({required this.controller});
  final EntryFormController controller;

  @override
  State<_PaymentRow> createState() => _PaymentRowState();
}

class _PaymentRowState extends State<_PaymentRow> {
  bool _open = false;

  String _summary(EntryFormController c) {
    if (!c.isCredit) {
      final m = c.draft.paymentMethod;
      return m == null || m == PaymentMethod.other ? 'À vista' : 'À vista · ${m.label}';
    }
    final preview = c.installmentPreview;
    if (c.creditTimes == 1 || preview == null) {
      return c.creditTimes == 1 ? 'Crédito à vista' : 'Crédito em ${c.creditTimes}x';
    }
    return 'Crédito em ${c.creditTimes}x de ${Money.format(preview.$1)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final preview = c.installmentPreview;
    return Column(
      children: [
        _Row(
          label: 'Pagamento',
          onTap: () => setState(() => _open = !_open),
          trailingIcon: _open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
          child: Text(
            _summary(c),
            style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
            textAlign: TextAlign.right,
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('À vista')),
                          ButtonSegment(value: true, label: Text('Crédito')),
                        ],
                        selected: {c.isCredit},
                        onSelectionChanged: (v) => c.setCredit(v.first),
                        showSelectedIcon: false,
                      ),
                      if (c.isCredit) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text('Vezes', style: context.text.bodyS),
                            const Spacer(),
                            IconButton.outlined(
                              tooltip: 'Menos vezes',
                              onPressed: c.creditTimes > 1
                                  ? () => c.setCreditTimes(c.creditTimes - 1)
                                  : null,
                              icon: const Icon(Icons.remove_rounded),
                            ),
                            SizedBox(
                              width: 56,
                              child: Text(
                                '${c.creditTimes}x',
                                style: AppText.moneyM.copyWith(
                                  fontSize: 18,
                                  color: context.palette.textPrimary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: 'Mais vezes',
                              onPressed: c.creditTimes < 48
                                  ? () => c.setCreditTimes(c.creditTimes + 1)
                                  : null,
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                        if (c.creditTimes > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              preview == null
                                  ? 'Informe o valor total para ver as parcelas.'
                                  : '${c.creditTimes}x de ${Money.format(preview.$1)}'
                                        '${preview.$2 != preview.$1 ? ' (1ª de ${Money.format(preview.$2)})' : ''}'
                                        ', uma por mês, todo dia ${c.billingDay}.',
                              style: context.text.bodyS.copyWith(fontSize: 12),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// Linha de aviso abaixo dos itens do card.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.palette.accentText),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: context.text.bodyS)),
      ],
    ),
  );
}

/// Uma linha avisando que vira lançamento mensal (a IA entendeu assinatura ou conta fixa).
class _RecurrenceNote extends StatelessWidget {
  const _RecurrenceNote({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final preview = c.installmentPreview;
    final text = switch (c.draft.recurrence) {
      RecurrenceKind.installment =>
        preview == null
            ? 'Parcelado em ${c.installments}x, uma parcela por mês.'
            : 'Parcelado: ${c.installments}x de ${Money.format(preview.$1)}'
                  '${preview.$2 != preview.$1 ? ' (1ª de ${Money.format(preview.$2)})' : ''}'
                  ', uma por mês.',
      RecurrenceKind.subscription =>
        'Assinatura: lançada todo dia ${c.billingDay}, até você cancelar em Custos fixos.',
      RecurrenceKind.fixedBill =>
        'Conta fixa: lançada todo dia ${c.billingDay}, até você cancelar em Custos fixos.',
      RecurrenceKind.none => '',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_repeat_rounded, size: 18, color: context.palette.accentText),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: context.text.bodyS)),
        ],
      ),
    );
  }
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
              style: context.text.bodyS.copyWith(color: p.accentText),
            ),
          ),
        Material(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            // Com muitos fixos, a lista rola dentro do card.
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: shown.length,
              separatorBuilder: (_, _) => const _Line(),
              itemBuilder: (_, i) {
                final r = shown[i];
                final selected = r.id == c.draft.recurrenceId;
                return InkWell(
                  onTap: () => c.selectFixed(r.id!),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Row(
                      children: [
                        CategoryIcon(icon: r.categoryIcon, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.description,
                                style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${r.kind.label} · ${Money.format(r.amountCents)} todo dia ${r.billingDay}',
                                style: context.text.bodyS,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                          color: selected ? p.accentText : p.textMuted,
                          semanticLabel: selected ? 'Selecionado' : null,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (!_showAll && c.fixedOptions.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _showAll = true),
              child: const Text('Não é esse? Escolher outro'),
            ),
          ),
        const _Note(
          icon: Icons.event_busy_rounded,
          text:
              'Para de lançar a partir do mês que vem. O que já foi lançado continua no histórico.',
        ),
        if (c.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              c.errorMessage!,
              style: context.text.bodyS.copyWith(color: p.expense),
              textAlign: TextAlign.center,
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
        SegmentedButton<ReserveMove>(
          segments: const [
            ButtonSegment(value: ReserveMove.deposit, label: Text('Guardar')),
            ButtonSegment(value: ReserveMove.withdraw, label: Text('Retirar')),
            ButtonSegment(value: ReserveMove.adjust, label: Text('Corrigir')),
          ],
          selected: {move},
          onSelectionChanged: (s) => c.setReserveMove(s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 12),
        Material(
          color: context.palette.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _AmountRow(controller: c),
              if (move != ReserveMove.adjust) ...[const _Line(), _DateRow(controller: c)],
            ],
          ),
        ),
        _Note(icon: Icons.savings_rounded, text: note),
        if (c.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              c.errorMessage!,
              style: context.text.bodyS.copyWith(color: context.palette.expense),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
