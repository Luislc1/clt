import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/features/entries/views/entry_pickers.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/entries/controllers/entry_field.dart';
import 'package:clt/features/entries/views/widgets/confirm_rows.dart';
import 'package:clt/features/entries/views/widgets/amount_header.dart';
import 'package:clt/features/entries/views/widgets/payment_picker.dart';
import 'package:clt/features/entries/views/entry_texts.dart';

class EntryBody extends StatelessWidget {
  const EntryBody({super.key, required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.draft;
    final selected = c.selectedCategory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmountHeader(controller: c),
        if (d.recurrence == RecurrenceKind.installment && c.installmentPreview != null) ...[
          const SizedBox(height: 12),
          _InstallmentLine(controller: c),
        ],
        const SizedBox(height: 10),
        ConfirmTextRow(
          label: 'Produto',
          value: d.description,
          hint: 'O que foi',
          onChanged: c.setDescription,
        ),
        ConfirmTextRow(
          label: 'Lugar',
          value: d.place,
          hint: 'Loja, site ou app',
          onChanged: c.setPlace,
        ),
        ConfirmRow(
          label: 'Categoria',
          onTap: () => showCategoryPicker(context, c),
          child: selected == null
              ? const MissingHint('Escolher')
              : CategoryChip(label: c.categoryLabel!, icon: selected.icon, slug: selected.slug),
        ),
        ConfirmRow(
          label: 'Data',
          onTap: () => pickEntryDate(context, c),
          error: c.errors[EntryField.date],
          note: c.dateWarning,
          child: d.date == null
              ? const MissingHint('Escolher')
              : Text(Dates.friendlyDay(d.date!), style: confirmValueStyle(context)),
        ),
        if (c.showPayment)
          ConfirmRow(
            label: 'Pagamento',
            onTap: () => showPaymentPicker(context, c),
            child: Text(paymentSummary(c), style: confirmValueStyle(context)),
          ),
      ],
    );
  }
}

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
