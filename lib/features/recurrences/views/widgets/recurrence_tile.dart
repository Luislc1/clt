import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/recurrences/controllers/recurrences_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/models/recurrence_item.dart';
import 'package:clt/features/entries/models/payment_method.dart';

class RecurrenceTile extends StatelessWidget {
  const RecurrenceTile({super.key, required this.item});
  final RecurrenceItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = item.recurrence;
    final tone = p.tone(r.categorySlug);
    final installment = r.kind == RecurrenceKind.installment && (r.totalInstallments ?? 0) > 0;
    final detail = installment
        ? [
            if (r.place != null && r.place != r.description) r.place!,
            '${item.charged.clamp(1, r.totalInstallments!)} de ${r.totalInstallments}',
          ].join(' · ')
        : ['todo dia ${r.billingDay}', ?_paymentWord(r.paymentMethod)].join(' · ');

    final (status, statusColor) = _status(p);
    return Semantics(
      button: true,
      hint: 'Editar ou cancelar',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _actions(context, r),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryIcon(icon: r.categoryIcon, slug: r.categorySlug, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.description,
                                style: context.text.h3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                detail,
                                style: context.text.bodyS,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Money.formatPlain(r.amountCents),
                              style: AppText.moneyM.copyWith(color: p.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              status,
                              style: context.text.caption.copyWith(
                                color: statusColor,
                                fontWeight: statusColor == p.income
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (installment) ...[
                      const SizedBox(height: 8),
                      ThinProgress(
                        value: (item.charged / r.totalInstallments!).clamp(0, 1).toDouble(),
                        color: tone.strong,
                        track: tone.tint,
                        height: 5,
                        semanticsLabel: 'Parcela ${item.charged} de ${r.totalInstallments}',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, Color) _status(AppPalette p) {
    final r = item.recurrence;
    final d = item.chargeThisMonth;
    if (item.missingThisMonth) return ('Não lançado', p.alertText);
    if (r.kind == RecurrenceKind.installment && item.lastMonth != null) {
      final last = item.lastMonth!;
      final now = Dates.today();
      final ahead = (last.year - now.year) * 12 + last.month - now.month;
      return (
        'termina em ${Dates.monthShort(last)}.${ahead < 11 ? '' : ' ${last.year}'}',
        p.textSecondary,
      );
    }
    if (d == null) return ('cancelado', p.textMuted);
    if (d == Dates.today()) return ('Lançado hoje', p.income);
    if (item.dueThisMonth) return ('Lançado', p.income);
    return ('dia ${d.day}', p.textSecondary);
  }

  static String? _paymentWord(PaymentMethod? m) => switch (m) {
    PaymentMethod.credit => 'cartão',
    PaymentMethod.debit => 'débito',
    PaymentMethod.pix => 'Pix',
    PaymentMethod.cash => 'dinheiro',
    PaymentMethod.other || null => null,
  };

  Future<void> _actions(BuildContext context, Recurrence r) async {
    final month = Dates.monthName(Dates.today());
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Text(r.description, style: sheet.text.h2),
              ),
              if (item.missingThisMonth)
                ListTile(
                  leading: Icon(Icons.replay_rounded, color: sheet.palette.alertText),
                  title: Text('Lançar em $month'),
                  subtitle: Text(
                    'O lançamento de $month foi excluído e não volta sozinho. '
                    'Lança ${Money.format(r.amountCents)} de novo.',
                  ),
                  onTap: () => Navigator.pop(sheet, 'launch'),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar valor e dia'),
                onTap: () => Navigator.pop(sheet, 'edit'),
              ),
              ListTile(
                leading: Icon(Icons.event_busy_outlined, color: sheet.palette.expense),
                title: Text('Cancelar', style: TextStyle(color: sheet.palette.expense)),
                subtitle: const Text('Deixa de lançar a partir do mês que vem'),
                onTap: () => Navigator.pop(sheet, 'cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'launch':
        await _launch(context, r, month);
      case 'edit':
        await _edit(context, r);
      case 'cancel':
        await _cancel(context, r);
    }
  }

  Future<void> _launch(BuildContext context, Recurrence r, String month) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<RecurrencesController>().launchThisMonth(r);
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? '${r.description} lançado em $month' : 'Já estava lançado em $month'),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, Recurrence r) async {
    final danger = context.palette.expense;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Cancelar ${r.description}?'),
        content: const Text(
          'Deixa de lançar a partir do mês que vem. A cobrança deste mês e os lançamentos '
          'já feitos continuam no histórico.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Sim, cancelar', style: TextStyle(color: danger)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<RecurrencesController>().cancel(r.id!);
    }
  }

  Future<void> _edit(BuildContext context, Recurrence r) async {
    final amount = TextEditingController(text: Money.formatPlain(r.amountCents));
    var day = r.billingDay;
    final result = await showDialog<(int, int)>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: Text(r.description),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: r.kind == RecurrenceKind.installment
                      ? r'Valor da parcela (R$)'
                      : r'Valor por mês (R$)',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: day,
                dropdownColor: context.palette.surface,
                decoration: const InputDecoration(labelText: 'Dia da cobrança'),
                items: [
                  for (var i = 1; i <= 31; i++) DropdownMenuItem(value: i, child: Text('Dia $i')),
                ],
                onChanged: (v) => setState(() => day = v ?? day),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Voltar')),
            TextButton(
              onPressed: () {
                final cents = Money.parse(amount.text);
                if (cents != null) Navigator.pop(c, (cents, day));
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    if (result != null && context.mounted) {
      await context.read<RecurrencesController>().updateAmountAndDay(
        r,
        amountCents: result.$1,
        billingDay: result.$2,
      );
    }
  }
}
