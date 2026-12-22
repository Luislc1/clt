import 'package:intl/intl.dart';

/// Datas no banco: 'AAAA-MM-DD'. Mês de referência: 'AAAA-MM' (RN-02).
class Dates {
  Dates._();

  static final DateFormat _iso = DateFormat('yyyy-MM-dd');
  static final DateFormat _br = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final DateFormat _dayMonth = DateFormat("d 'de' MMM", 'pt_BR');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy', 'pt_BR');
  static final DateFormat _weekdayDay = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');

  static DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static String toIso(DateTime d) => _iso.format(d);

  static DateTime? tryParseIso(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final d = _iso.parseStrict(s);
      return DateTime(d.year, d.month, d.day);
    } catch (_) {
      return null;
    }
  }

  static DateTime fromIso(String s) => tryParseIso(s)!;

  static String toBr(DateTime d) => _br.format(d);
  static String toDayMonth(DateTime d) => _dayMonth.format(d);

  static String monthLabel(DateTime d) => _capitalize(_monthYear.format(d));

  /// Cabeçalho de dia no histórico: "Hoje", "Ontem" ou "Sexta-feira, 18 de dezembro".
  static String dayHeader(DateTime d, {DateTime? today}) {
    final t = today ?? Dates.today();
    final day = DateTime(d.year, d.month, d.day);
    if (day == t) return 'Hoje';
    if (day == t.subtract(const Duration(days: 1))) return 'Ontem';
    return _capitalize(_weekdayDay.format(day));
  }

  /// Data curta no card de confirmação: "Hoje", "Ontem", "Amanhã" ou "18/12/2026".
  static String shortDay(DateTime d, {DateTime? today}) {
    final t = today ?? Dates.today();
    final day = DateTime(d.year, d.month, d.day);
    if (day == t) return 'Hoje';
    if (day == DateTime(t.year, t.month, t.day - 1)) return 'Ontem';
    if (day == DateTime(t.year, t.month, t.day + 1)) return 'Amanhã';
    return toBr(day);
  }

  static final DateFormat _month = DateFormat('MMMM', 'pt_BR');
  static final DateFormat _monthShort = DateFormat('MMM', 'pt_BR');

  /// "dezembro"
  static String monthName(DateTime d) => _month.format(d);

  /// "Dezembro" (com o ano se não for o ano de hoje: "Dezembro 2025").
  static String monthTitle(DateTime d, {DateTime? today}) {
    final t = today ?? Dates.today();
    final name = _capitalize(monthName(d));
    return d.year == t.year ? name : '$name ${d.year}';
  }

  /// "dez" (sem ponto), para a linha do tempo das parcelas.
  static String monthShort(DateTime d) => _monthShort.format(d).replaceAll('.', '');

  /// "Hoje", "Ontem" ou "15 de dez." (com o ano se for outro ano): listas e histórico.
  static String compactDay(DateTime d, {DateTime? today}) {
    final t = today ?? Dates.today();
    final day = DateTime(d.year, d.month, d.day);
    if (day == t) return 'Hoje';
    if (day == DateTime(t.year, t.month, t.day - 1)) return 'Ontem';
    return day.year == t.year ? toDayMonth(day) : '${toDayMonth(day)} ${day.year}';
  }

  /// "Hoje, 22 de dez.", "Ontem, 21 de dez.", "15 de dez." (com o ano se for outro ano).
  static String friendlyDay(DateTime d, {DateTime? today}) {
    final t = today ?? Dates.today();
    final day = DateTime(d.year, d.month, d.day);
    final dm = day.year == t.year ? toDayMonth(day) : '${toDayMonth(day)} ${day.year}';
    if (day == t) return 'Hoje, $dm';
    if (day == DateTime(t.year, t.month, t.day - 1)) return 'Ontem, $dm';
    if (day == DateTime(t.year, t.month, t.day + 1)) return 'Amanhã, $dm';
    return dm;
  }

  static String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String refMonth(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  static DateTime firstDayOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  static DateTime lastDayOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);
  static int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  static DateTime addMonths(DateTime d, int months) => DateTime(d.year, d.month + months, 1);

  /// Dia de cobrança limitado ao último dia do mês (dia 31 em fevereiro -> 28/29).
  static DateTime billingDate(int year, int month, int billingDay) {
    final day = billingDay.clamp(1, daysInMonth(year, month));
    return DateTime(year, month, day);
  }
}
