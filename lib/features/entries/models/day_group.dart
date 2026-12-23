import 'package:clt/features/entries/models/entry.dart';

class DayGroup {
  const DayGroup(this.date, this.entries);

  final DateTime date;
  final List<Entry> entries;

  int get balanceCents => entries.fold(0, (sum, e) => sum + e.signedCents);

  static List<DayGroup> group(Iterable<Entry> entries, {bool newestFirst = false}) {
    final days = <DateTime>[];
    final byDay = <DateTime, List<Entry>>{};
    for (final entry in entries) {
      final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
      if (!byDay.containsKey(day)) days.add(day);
      byDay.putIfAbsent(day, () => []).add(entry);
    }
    if (newestFirst) days.sort((a, b) => b.compareTo(a));
    return [for (final day in days) DayGroup(day, byDay[day]!)];
  }
}
