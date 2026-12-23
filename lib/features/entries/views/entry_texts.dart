import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';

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
