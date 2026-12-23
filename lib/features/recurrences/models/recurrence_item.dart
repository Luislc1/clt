import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';

class RecurrenceItem {
  const RecurrenceItem(
    this.recurrence,
    this.charged, {
    this.chargeThisMonth,
    this.lastMonth,
    this.launched = false,
  });

  final Recurrence recurrence;
  final int charged;
  final DateTime? chargeThisMonth;
  final DateTime? lastMonth;
  final bool launched;

  bool get dueThisMonth {
    final date = chargeThisMonth;
    return date != null && !date.isAfter(Dates.today());
  }

  bool get missingThisMonth => dueThisMonth && !launched;
}
