import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/recurrences/models/recurrence_item.dart';

class ChargeCalendar extends StatelessWidget {
  const ChargeCalendar({super.key, required this.items});
  final List<RecurrenceItem> items;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = Dates.today();
    final first = Dates.firstDayOfMonth(today);
    final days = Dates.daysInMonth(today.year, today.month);
    final offset = first.weekday % 7;
    final byDay = <int, List<RecurrenceItem>>{};
    for (final i in items) {
      final d = i.chargeThisMonth;
      if (d != null) byDay.putIfAbsent(d.day, () => []).add(i);
    }

    Widget cell(int day) {
      final charges = byDay[day] ?? const <RecurrenceItem>[];
      final isToday = day == today.day;
      final past = day < today.day;
      final tone = charges.isEmpty ? null : p.tone(charges.first.recurrence.categorySlug);
      final fill = isToday ? p.ink : (charges.isNotEmpty && past ? tone!.tint : Colors.transparent);
      final textColor = isToday
          ? p.onInk
          : (day > today.day ? p.textMuted.withValues(alpha: 0.7) : p.textPrimary);
      final names = charges.map((i) => i.recurrence.description).join(', ');
      return Semantics(
        label: charges.isEmpty ? 'Dia $day' : 'Dia $day: $names',
        excludeSemantics: true,
        child: Container(
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(10)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: AppText.bodyM.copyWith(
                  color: textColor,
                  fontSize: 13.5,
                  fontWeight: isToday || charges.isNotEmpty ? FontWeight.w700 : FontWeight.w500,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final i in charges.take(3))
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: isToday
                              ? AppColors.gold
                              : p.tone(i.recurrence.categorySlug).strong,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final cells = <Widget>[
      for (var i = 0; i < offset; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++) cell(d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Dates.monthTitle(today),
                    style: context.text.h2.copyWith(fontSize: 15),
                  ),
                ),
                Text('dias de cobrança', style: context.text.bodyS.copyWith(color: p.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final w in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: AppText.bodyS.copyWith(
                        color: p.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var r = 0; r < cells.length; r += 7)
            Row(children: [for (final c in cells.sublist(r, r + 7)) Expanded(child: c)]),
        ],
      ),
    );
  }
}
