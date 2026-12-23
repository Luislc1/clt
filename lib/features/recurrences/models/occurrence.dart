import 'package:clt/core/utils/dates.dart';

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
