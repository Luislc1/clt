import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/occurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';

class RecurrenceEngine {
  const RecurrenceEngine();

  List<Occurrence> dueOccurrences(Recurrence r, DateTime today) {
    final result = <Occurrence>[];
    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    final todayDay = DateTime(today.year, today.month, today.day);

    var cursor = DateTime(start.year, start.month, 1);
    var index = 0;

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

      if (afterStart) index++;
      cursor = Dates.addMonths(cursor, 1);
    }
    return result;
  }

  DateTime firstChargeMonth(Recurrence r) {
    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    final first = Dates.billingDate(start.year, start.month, r.billingDay);
    final month = DateTime(start.year, start.month, 1);
    return first.isBefore(start) ? Dates.addMonths(month, 1) : month;
  }
}
