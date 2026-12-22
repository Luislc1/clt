import 'package:material_ui/material_ui.dart';

import '../../controllers/entry_form_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/category.dart';
import '../../models/enums.dart';
import '../widgets/category_icon.dart';
import '../widgets/ui.dart';

/// Peças do formulário usadas no "Entendi assim" (voz) e no "Lançar digitando".

/// Categoria como quadrado com o tom dela e o nome embaixo. Escolhida: anel na cor forte.
class CategoryTileButton extends StatelessWidget {
  const CategoryTileButton({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
    this.size = 52,
  });

  final EntryCategory category;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = context.palette.tone(category.slug);
    return Semantics(
      button: true,
      selected: selected,
      label: category.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size + 18,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.36),
                  border: Border.all(
                    color: selected ? tone.strong : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: tone.tint,
                    borderRadius: BorderRadius.circular(size * 0.3),
                  ),
                  child: Icon(categoryIconData(category.icon), color: tone.icon, size: size * 0.42),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.name,
                style: AppText.bodyS.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? tone.icon : context.palette.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Ver todas": todas as categorias do tipo numa folha. Escolher fecha a folha.
Future<void> showCategoryPicker(BuildContext context, EntryFormController c) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => ListenableBuilder(
        listenable: c,
        builder: (sheet, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Categoria', style: sheet.text.h2),
              const SizedBox(height: 18),
              Wrap(
                spacing: 4,
                runSpacing: 16,
                children: [
                  for (final cat in c.categories)
                    CategoryTileButton(
                      category: cat,
                      size: 48,
                      selected: c.selectedCategory?.slug == cat.slug,
                      onTap: () {
                        c.selectCategory(cat.slug);
                        Navigator.of(sheet).pop();
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

/// Calendário para "Outra data" e para a linha Data.
Future<void> pickEntryDate(BuildContext context, EntryFormController c) async {
  final today = Dates.today();
  final picked = await showDatePicker(
    context: context,
    initialDate: c.draft.date ?? today,
    firstDate: DateTime(today.year - 5),
    lastDate: DateTime(today.year + 2),
    helpText: 'Data do lançamento',
    cancelText: 'Cancelar',
    confirmText: 'OK',
  );
  if (picked != null) c.setDate(picked);
}

/// Chips de escolha única ("Hoje | Ontem | Outra data").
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

/// Quantas vezes no parcelado: − 3x + e a prévia "3x de R$ 29,97".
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

/// Opções de "Como pagou".
const paymentOptions = [
  (PaymentMode.cash, 'À vista'),
  (PaymentMode.installments, 'Parcelado'),
  (PaymentMode.monthly, 'Todo mês'),
];

/// Pagamento numa folha (linha "Pagamento" do "Entendi assim").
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

/// O detalhe abaixo de "Como pagou": as vezes do parcelado ou o dia do "Todo mês".
class PaymentNote extends StatelessWidget {
  const PaymentNote({super.key, required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return switch (c.paymentMode) {
      PaymentMode.installments => InstallmentsStepper(controller: c),
      PaymentMode.monthly => InfoBox(
        icon: Icons.autorenew_rounded,
        child: Text(
          '${c.draft.recurrence == RecurrenceKind.subscription ? 'Assinatura' : 'Conta fixa'}: '
          'lançada todo dia ${c.billingDay}, até você cancelar em Custos fixos.',
        ),
      ),
      PaymentMode.cash => const SizedBox.shrink(),
    };
  }
}

/// "Crédito · parcelado", "À vista · Pix", "Todo mês · dia 22".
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

/// O texto do aviso de recorrência ("Vou lançar R$ 66,67 todo dia 22, até fevereiro…").
String? recurrenceSentence(EntryFormController c) {
  final d = c.draft;
  switch (d.recurrence) {
    case RecurrenceKind.installment:
      final preview = c.installmentPreview;
      if (preview == null) return null;
      final start = d.date ?? Dates.today();
      final first = Dates.billingDate(start.year, start.month, c.billingDay);
      final firstMonth = first.isBefore(start) ? Dates.addMonths(start, 1) : start;
      final last = Dates.addMonths(firstMonth, c.installments - 1);
      return 'Vou lançar ${Money.format(preview.$1)} todo dia ${c.billingDay}, '
          'até ${Dates.monthName(last)}. As parcelas aparecem em Custos fixos.';
    case RecurrenceKind.subscription:
    case RecurrenceKind.fixedBill:
      final amount = d.amountCents;
      return 'Vou lançar ${amount == null ? 'o valor' : Money.format(amount)} todo dia '
          '${c.billingDay}, até você cancelar. Fica em Custos fixos.';
    case RecurrenceKind.none:
      return null;
  }
}

/// Meses das parcelas: "dez — jan — fev" (o primeiro cheio). Com muitas, "dez — … — mai".
List<String> installmentMonths(EntryFormController c) {
  final d = c.draft;
  final start = d.date ?? Dates.today();
  final first = Dates.billingDate(start.year, start.month, c.billingDay);
  final firstMonth = first.isBefore(start) ? Dates.addMonths(start, 1) : start;
  final n = c.installments;
  if (n <= 4) return [for (var i = 0; i < n; i++) Dates.monthShort(Dates.addMonths(firstMonth, i))];
  return [
    Dates.monthShort(firstMonth),
    Dates.monthShort(Dates.addMonths(firstMonth, 1)),
    '…',
    Dates.monthShort(Dates.addMonths(firstMonth, n - 1)),
  ];
}
