import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/entries/views/entry_pickers.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/controllers/entry_field.dart';
import 'package:clt/features/entries/controllers/payment_mode.dart';
import 'package:clt/features/entries/views/widgets/big_amount_field.dart';
import 'package:clt/features/entries/views/widgets/labeled_field.dart';
import 'package:clt/features/entries/views/widgets/category_strip.dart';
import 'package:clt/features/entries/views/widgets/payment_picker.dart';

enum _When { today, yesterday, other }

class ManualEntryForm extends StatelessWidget {
  const ManualEntryForm({super.key});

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
                        BigAmountField(controller: c),
                        const SizedBox(height: 26),
                        LabeledField(
                          label: 'O que foi',
                          hint: d.type == EntryType.expense ? 'Ex.: Ração' : 'Ex.: Bônus',
                          initial: d.description,
                          onChanged: c.setDescription,
                        ),
                        const SizedBox(height: 12),
                        LabeledField(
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
                        CategoryStrip(controller: c),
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
