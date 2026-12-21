import '../core/utils/dates.dart';
import '../models/enums.dart';
import '../models/recurrence.dart';

/// Um mês que a recorrência deve lançar.
class Occurrence {
  const Occurrence({
    required this.refMonth,
    required this.date,
    required this.amountCents,
    this.installmentNumber,
  });

  final String refMonth;
  final DateTime date;
  final int amountCents;
  final int? installmentNumber;

  @override
  String toString() =>
      'Occurrence($refMonth, ${Dates.toIso(date)}, $amountCents, $installmentNumber)';
}

/// Regras puras do motor de recorrência (docs/ARQUITETURA.md §5). Sem banco, fácil de testar.
class RecurrenceEngine {
  const RecurrenceEngine();

  /// Todos os meses devidos até `today` (inclusive). O repositório ignora os já lançados.
  List<Occurrence> dueOccurrences(Recurrence r, DateTime today) {
    final result = <Occurrence>[];
    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    final todayDay = DateTime(today.year, today.month, today.day);

    var cursor = DateTime(start.year, start.month, 1);
    var index = 0; // meses desde o início

    while (!cursor.isAfter(todayDay)) {
      final date = Dates.billingDate(cursor.year, cursor.month, r.billingDay);
      final installment = r.kind == RecurrenceKind.installment ? index + 1 : null;

      if (installment != null &&
          r.totalInstallments != null &&
          installment > r.totalInstallments!) {
        break;
      }

      final afterStart = !date.isBefore(start);
      final notFuture = !date.isAfter(todayDay);
      final beforeEnd = r.endDate == null || !date.isAfter(r.endDate!);

      if (beforeEnd == false) break;

      if (afterStart && notFuture) {
        final amount = (installment == 1 && r.firstAmountCents != null)
            ? r.firstAmountCents!
            : r.amountCents;
        result.add(
          Occurrence(
            refMonth: Dates.refMonth(date),
            date: date,
            amountCents: amount,
            installmentNumber: installment,
          ),
        );
      }

      // Parcelas contam a partir do primeiro mês efetivamente cobrado.
      if (afterStart) index++;
      cursor = Dates.addMonths(cursor, 1);
    }
    return result;
  }

  /// Mês (dia 1) da primeira cobrança: o mês de início, ou o seguinte se o dia de cobrança
  /// já tinha passado na data inicial. Usado para não renumerar parcelas ao trocar o dia.
  DateTime firstChargeMonth(Recurrence r) {
    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    final first = Dates.billingDate(start.year, start.month, r.billingDay);
    final month = DateTime(start.year, start.month, 1);
    return first.isBefore(start) ? Dates.addMonths(month, 1) : month;
  }
}
