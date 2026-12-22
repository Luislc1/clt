import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/entry_form_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../../models/enums.dart';
import '../widgets/ui.dart';
import 'confirm_entry_sheet.dart';
import 'entry_pickers.dart';

/// "Lançar digitando" (RF-07): o "+" da tela inicial, "Digitar em vez de falar" e a edição
/// de um lançamento. Só valor, categoria e data são obrigatórios; o botão diz o que falta.
class ManualEntryView extends StatelessWidget {
  const ManualEntryView({super.key, required this.draft});

  final EntryDraft draft;

  /// Abre a tela. Ao salvar, recarrega a tela inicial e mostra o aviso.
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
      entries: c.read(),
      recurrences: c.read(),
      salaries: c.read(),
      reserve: c.read(),
    )..init(),
    child: const _ManualForm(),
  );
}

enum _When { today, yesterday, other }

class _ManualForm extends StatelessWidget {
  const _ManualForm();

  Future<void> _confirm(BuildContext context, EntryFormController c) async {
    FocusScope.of(context).unfocus();
    if (await c.confirm() && context.mounted) Navigator.of(context).pop(true);
  }

  _When _whenOf(DateTime? d) {
    final t = Dates.today();
    if (d == null || d == t) return _When.today;
    if (d == DateTime(t.year, t.month, t.day - 1)) return _When.yesterday;
    return _When.other;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EntryFormController>();
    final p = context.palette;
    final d = c.draft;
    final when = _whenOf(d.date);
    final today = Dates.today();

    return Scaffold(
      backgroundColor: p.surface,
      body: SafeArea(
        child: c.loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.isEditing ? 'Editar lançamento' : 'Lançar digitando',
                                style: context.text.title,
                              ),
                            ),
                            CircleIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Fechar',
                              filled: true,
                              onPressed: c.saving ? null : () => Navigator.of(context).pop(false),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        PillSegmented<EntryType>(
                          options: const [
                            (EntryType.expense, 'Gastei'),
                            (EntryType.income, 'Recebi'),
                          ],
                          selected: d.type,
                          onChanged: c.setType,
                        ),
                        const SizedBox(height: 30),
                        Center(child: Text('VALOR', style: context.text.label)),
                        const SizedBox(height: 4),
                        _BigAmountField(controller: c),
                        const SizedBox(height: 26),
                        _LabeledField(
                          label: 'O que foi',
                          hint: d.type == EntryType.expense ? 'Ex.: Ração' : 'Ex.: Bônus',
                          initial: d.description,
                          onChanged: c.setDescription,
                        ),
                        const SizedBox(height: 12),
                        _LabeledField(
                          label: 'Onde',
                          hint: 'Loja, site ou app',
                          initial: d.place,
                          onChanged: c.setPlace,
                          optional: true,
                        ),
                        if (d.transcript != null && !c.isEditing) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Você disse: “${d.transcript}”',
                            style: context.text.bodyS.copyWith(color: p.textMuted),
                          ),
                        ],
                        const SizedBox(height: 22),
                        SectionLabel(
                          'Categoria',
                          trailing: LinkText(
                            'Ver todas',
                            onTap: () => showCategoryPicker(context, c),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _CategoryStrip(controller: c),
                        const SizedBox(height: 24),
                        const SectionLabel('Quando'),
                        const SizedBox(height: 12),
                        ChoiceRow<_When>(
                          options: [
                            (_When.today, 'Hoje'),
                            (_When.yesterday, 'Ontem'),
                            (
                              _When.other,
                              when == _When.other && d.date != null
                                  ? Dates.friendlyDay(d.date!)
                                  : 'Outra data',
                            ),
                          ],
                          selected: when,
                          onTap: (w) => switch (w) {
                            _When.today => c.setDate(today),
                            _When.yesterday => c.setDate(today.subtract(const Duration(days: 1))),
                            _When.other => pickEntryDate(context, c),
                          },
                        ),
                        if (c.dateWarning != null || c.errors[EntryField.date] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              c.errors[EntryField.date] ?? c.dateWarning!,
                              style: context.text.bodyS.copyWith(color: p.alertText),
                            ),
                          ),
                        if (c.showPayment) ...[
                          const SizedBox(height: 24),
                          const SectionLabel('Como pagou'),
                          const SizedBox(height: 12),
                          ChoiceRow<PaymentMode>(
                            options: paymentOptions,
                            selected: c.paymentMode,
                            onTap: c.setPaymentMode,
                          ),
                          const SizedBox(height: 12),
                          PaymentNote(controller: c),
                        ],
                        if (c.isSalary) ...[
                          const SizedBox(height: 16),
                          InfoBox(
                            icon: Icons.payments_outlined,
                            iconColor: p.income,
                            child: Text(
                              'Vira o salário de ${Dates.monthName(d.date ?? today)} '
                              'e substitui o valor informado antes.',
                            ),
                          ),
                        ],
                        if (c.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              c.errorMessage!,
                              style: context.text.bodyS.copyWith(color: p.alertText),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: FilledButton(
                      onPressed: c.canConfirm ? () => _confirm(context, c) : null,
                      child: c.saving
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent),
                            )
                          : Text(c.missingReason ?? (c.isEditing ? 'Salvar' : 'Lançar')),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// "R$ 89,90|": o valor grande no centro, com o cursor dourado.
class _BigAmountField extends StatefulWidget {
  const _BigAmountField({required this.controller});
  final EntryFormController controller;

  @override
  State<_BigAmountField> createState() => _BigAmountFieldState();
}

class _BigAmountFieldState extends State<_BigAmountField> {
  late final _text = TextEditingController(
    text: widget.controller.draft.amountCents == null
        ? ''
        : Money.formatPlain(widget.controller.draft.amountCents!),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppText.moneyHero.copyWith(
      fontSize: 44,
      color: p.textPrimary,
      letterSpacing: -1.2,
    );
    return Semantics(
      label: 'Valor em reais',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(r'R$ ', style: style.copyWith(fontSize: 24, color: p.textMuted)),
          Flexible(
            child: IntrinsicWidth(
              child: TextField(
                controller: _text,
                autofocus: widget.controller.draft.amountCents == null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                style: style,
                cursorColor: AppColors.goldDeep,
                cursorWidth: 3,
                cursorHeight: 42,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: '0,00',
                  hintStyle: style.copyWith(color: p.border),
                ),
                onChanged: widget.controller.setAmountText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo cheio com o rótulo à esquerda ("O que foi  Ração").
class _LabeledField extends StatefulWidget {
  const _LabeledField({
    required this.label,
    required this.hint,
    required this.initial,
    required this.onChanged,
    this.optional = false,
  });

  final String label;
  final String hint;
  final String? initial;
  final ValueChanged<String> onChanged;
  final bool optional;

  @override
  State<_LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<_LabeledField> {
  late final _text = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: p.surfaceRaised, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(widget.label, style: AppText.bodyM.copyWith(color: p.textSecondary)),
          ),
          Expanded(
            child: TextField(
              controller: _text,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              style: AppText.bodyL.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: widget.hint,
                hintStyle: AppText.bodyL.copyWith(color: p.textMuted),
              ),
              onChanged: (v) {
                if (widget.optional) setState(() {});
                widget.onChanged(v);
              },
            ),
          ),
          if (widget.optional && _text.text.isEmpty)
            Text('opcional', style: AppText.caption.copyWith(color: p.textMuted)),
        ],
      ),
    );
  }
}

/// As categorias numa fileira que rola para o lado.
class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SizedBox(
      height: 86,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          for (final cat in c.categories)
            CategoryTileButton(
              category: cat,
              selected: c.selectedCategory?.slug == cat.slug,
              onTap: () => c.selectCategory(cat.slug),
            ),
        ],
      ),
    );
  }
}
