import 'package:clt/core/utils/dates.dart';

abstract final class MonthRange {
  static (String, String) of(DateTime month) =>
      (Dates.toIso(Dates.firstDayOfMonth(month)), Dates.toIso(Dates.lastDayOfMonth(month)));
}
