import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/entries/controllers/payment_mode.dart';
import 'package:clt/features/entries/models/payment_method.dart';
import 'package:clt/features/entries/views/entry_pickers.dart';

class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({super.key, required this.options, required this.selected, required this.onTap});

  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onTap;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final (value, label) in options)
        ChoiceChip(
          label: Text(label),
          selected: value == selected,
          onSelected: (_) => onTap(value),
          labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        ),
    ],
  );
}

class InstallmentsStepper extends StatelessWidget {
  const InstallmentsStepper({super.key, required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final p = context.palette;
    final preview = c.installmentPreview;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(color: p.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              preview == null
                  ? 'Em quantas vezes?'
                  : '${c.creditTimes}x de ${Money.format(preview.$1)}',
              style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: 'Menos vezes',
            onPressed: c.creditTimes > 2 ? () => c.setCreditTimes(c.creditTimes - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '${c.creditTimes}x',
              style: AppText.moneyM.copyWith(fontSize: 15, color: p.textPrimary),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            tooltip: 'Mais vezes',
            onPressed: c.creditTimes < 48 ? () => c.setCreditTimes(c.creditTimes + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

const paymentOptions = [
  (PaymentMode.cash, 'À vista'),
  (PaymentMode.installments, 'Parcelado'),
  (PaymentMode.monthly, 'Todo mês'),
];

Future<void> showPaymentPicker(BuildContext context, EntryFormController c) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => ListenableBuilder(
        listenable: c,
        builder: (sheet, _) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Como pagou', style: sheet.text.h2),
              const SizedBox(height: 16),
              ChoiceRow<PaymentMode>(
                options: paymentOptions,
                selected: c.paymentMode,
                onTap: c.setPaymentMode,
              ),
              const SizedBox(height: 14),
              PaymentNote(controller: c),
              const SizedBox(height: 20),
              FilledButton(onPressed: () => Navigator.of(sheet).pop(), child: const Text('Pronto')),
            ],
          ),
        ),
      ),
    );

String paymentSummary(EntryFormController c) {
  switch (c.paymentMode) {
    case PaymentMode.installments:
      return 'Crédito · ${c.creditTimes}x';
    case PaymentMode.monthly:
      return 'Todo mês · dia ${c.billingDay}';
    case PaymentMode.cash:
      final m = c.draft.paymentMethod;
      if (m == PaymentMethod.credit) return 'Crédito à vista';
      return m == null || m == PaymentMethod.other ? 'À vista' : 'À vista · ${m.label}';
  }
}
