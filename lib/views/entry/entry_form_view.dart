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
import '../widgets/category_icon.dart';
import '../widgets/glass_card.dart';

/// Confirmação obrigatória (voz), lançamento manual e edição (RF-03, RF-07, RF-09).
class EntryFormView extends StatelessWidget {
  const EntryFormView({super.key, required this.draft});

  final EntryDraft draft;

  /// Abre o formulário. Ao salvar, recarrega a tela inicial e mostra o aviso.
  /// Retorna true = salvou; false = "Corrigir" (gravar de novo); null = voltou sem salvar.
  static Future<bool?> open(BuildContext context, EntryDraft draft) async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => EntryFormView(draft: draft)));
    if (saved == true && context.mounted) {
      context.read<HomeController>().load();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(draft.editingEntryId != null ? 'Lançamento atualizado' : 'Lançado')),
      );
    }
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => EntryFormController(
        draft: draft,
        categories: c.read(),
        entries: c.read(),
        recurrences: c.read(),
      )..init(),
      child: const _EntryForm(),
    );
  }
}

class _EntryForm extends StatefulWidget {
  const _EntryForm();

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late final TextEditingController _place;
  late final TextEditingController _custom;

  @override
  void initState() {
    super.initState();
    final d = context.read<EntryFormController>().draft;
    _amount = TextEditingController(
      text: d.amountCents == null ? '' : Money.formatPlain(d.amountCents!),
    );
    _description = TextEditingController(text: d.description ?? '');
    _place = TextEditingController(text: d.place ?? '');
    _custom = TextEditingController(text: d.customCategory ?? '');
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _place.dispose();
    _custom.dispose();
    super.dispose();
  }

  Future<void> _confirm(EntryFormController c) async {
    FocusScope.of(context).unfocus();
    final ok = await c.confirm();
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<EntryFormController>();
    final d = c.draft;
    final errors = c.errors;

    final title = c.isEditing
        ? 'Editar lançamento'
        : (c.fromVoice ? 'Confira o lançamento' : 'Novo lançamento');

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: c.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (d.transcript != null && !c.isEditing) ...[
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.mic_rounded, color: AppColors.gold, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '“${d.transcript}”',
                            style: AppText.bodyS.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (errors.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Complete os campos destacados para confirmar.',
                      style: AppText.bodyS.copyWith(color: AppColors.expense),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],

                const _Section('Tipo'),
                SegmentedButton<EntryType>(
                  segments: const [
                    ButtonSegment(value: EntryType.expense, label: Text('Despesa')),
                    ButtonSegment(value: EntryType.income, label: Text('Receita')),
                  ],
                  selected: {d.type},
                  onSelectionChanged: (s) => c.setType(s.first),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: AppText.moneyM.copyWith(fontSize: 22, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: d.recurrence == RecurrenceKind.installment
                        ? r'Valor total (R$)'
                        : r'Valor (R$)',
                    errorText: errors[EntryField.amount],
                  ),
                  onChanged: c.setAmountText,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _description,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Produto ou serviço',
                    errorText: errors[EntryField.description],
                  ),
                  onChanged: c.setDescription,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _place,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: d.channel == Channel.online ? 'Loja ou site' : 'Lugar',
                    helperText: d.type == EntryType.income ? 'Opcional' : null,
                    errorText: errors[EntryField.place],
                  ),
                  onChanged: c.setPlace,
                ),
                const SizedBox(height: 14),
                _DateField(
                  date: d.date,
                  error: errors[EntryField.date],
                  warning: c.dateWarning,
                  onPick: c.setDate,
                ),
                const SizedBox(height: 24),

                _Section('Categoria', error: errors[EntryField.category]),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in c.categories)
                      ChoiceChip(
                        avatar: Icon(
                          categoryIconData(cat.icon),
                          size: 16,
                          color: d.categorySlug == cat.slug ? AppColors.background : AppColors.gold,
                        ),
                        label: Text(cat.name),
                        selected: d.categorySlug == cat.slug,
                        onSelected: (_) => c.selectCategory(cat.slug),
                      ),
                  ],
                ),
                if (c.showCustomCategory) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: _custom,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Qual categoria?',
                      hintText: 'Ex.: Hobbies, Presentes',
                      errorText: errors[EntryField.customCategory],
                    ),
                    onChanged: c.setCustomCategory,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: c.saveAsNewCategory,
                    onChanged: (v) => c.setSaveAsNewCategory(v ?? false),
                    title: const Text('Salvar como nova categoria', style: AppText.bodyM),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
                const SizedBox(height: 24),

                const _Section('Onde foi'),
                SegmentedButton<Channel>(
                  segments: const [
                    ButtonSegment(value: Channel.inPerson, label: Text('Presencial')),
                    ButtonSegment(value: Channel.online, label: Text('Online')),
                  ],
                  selected: {d.channel},
                  onSelectionChanged: (s) => c.setChannel(s.first),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: 24),

                const _Section('Pagamento (opcional)'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in PaymentMethod.values)
                      ChoiceChip(
                        label: Text(p.label),
                        selected: d.paymentMethod == p,
                        onSelected: (sel) => c.setPayment(sel ? p : null),
                      ),
                  ],
                ),

                if (d.type == EntryType.expense && !c.isEditing) ...[
                  const SizedBox(height: 24),
                  const _Section('Repetição'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in RecurrenceKind.values)
                        ChoiceChip(
                          label: Text(k.label),
                          selected: d.recurrence == k,
                          onSelected: (_) => c.setRecurrence(k),
                        ),
                    ],
                  ),
                  if (d.recurrence.isRecurring) ...[
                    const SizedBox(height: 14),
                    _RecurrenceDetails(controller: c),
                  ],
                ],

                if (c.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(c.errorMessage!, style: AppText.bodyM.copyWith(color: AppColors.expense)),
                ],
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              if (c.fromVoice && !c.isEditing) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: c.saving ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Corrigir'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: c.canConfirm ? () => _confirm(c) : null,
                  child: c.saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.background,
                          ),
                        )
                      : Text(c.isEditing ? 'Salvar' : 'Confirmar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text, {this.error});
  final String text;
  final String? error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Text(text.toUpperCase(), style: AppText.label),
        if (error != null) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              error!,
              style: AppText.bodyS.copyWith(color: AppColors.expense, fontSize: 12),
            ),
          ),
        ],
      ],
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.date,
    required this.error,
    required this.warning,
    required this.onPick,
  });

  final DateTime? date;
  final String? error;
  final String? warning;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final today = Dates.today();
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? today,
          firstDate: DateTime(today.year - 5),
          lastDate: DateTime(today.year + 2),
          helpText: 'Data do lançamento',
          cancelText: 'Cancelar',
          confirmText: 'OK',
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Data',
          errorText: error,
          helperText: warning,
          helperStyle: warning == null ? null : AppText.bodyS.copyWith(color: AppColors.gold),
          suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
        ),
        child: Text(date == null ? 'Escolher' : Dates.toBr(date!), style: AppText.bodyL),
      ),
    );
  }
}

class _RecurrenceDetails extends StatelessWidget {
  const _RecurrenceDetails({required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.draft;
    final errors = c.errors;
    final preview = c.installmentPreview;
    final installmentText = preview == null
        ? 'Informe o valor total para ver as parcelas.'
        : '${d.installments}x de ${Money.format(preview.$1)}'
              '${preview.$2 != preview.$1 ? ' (1ª de ${Money.format(preview.$2)})' : ''}'
              ', lançadas uma por mês.';

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (d.recurrence == RecurrenceKind.installment) ...[
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: const ValueKey('installments'),
                    initialValue: d.installments,
                    decoration: InputDecoration(
                      labelText: 'Parcelas',
                      errorText: errors[EntryField.installments],
                    ),
                    dropdownColor: AppColors.surface,
                    items: [
                      for (var i = 2; i <= 48; i++)
                        DropdownMenuItem(value: i, child: Text('${i}x')),
                    ],
                    onChanged: (v) {
                      if (v != null) c.setInstallments(v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: DropdownButtonFormField<int>(
                  key: const ValueKey('billing-day'),
                  initialValue: d.billingDay,
                  decoration: InputDecoration(
                    labelText: 'Dia da cobrança',
                    errorText: errors[EntryField.billingDay],
                  ),
                  dropdownColor: AppColors.surface,
                  items: [
                    for (var i = 1; i <= 31; i++) DropdownMenuItem(value: i, child: Text('Dia $i')),
                  ],
                  onChanged: (v) {
                    if (v != null) c.setBillingDay(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(switch (d.recurrence) {
            RecurrenceKind.installment => installmentText,
            RecurrenceKind.subscription =>
              'Vira custo mensal: lançado todo mês até você cancelar em Fixos do mês.',
            RecurrenceKind.fixedBill =>
              'Conta fixa: lançada todo mês até você cancelar em Fixos do mês.',
            RecurrenceKind.none => '',
          }, style: AppText.bodyS),
        ],
      ),
    );
  }
}
