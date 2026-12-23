import 'package:intl/intl.dart';

class Money {
  Money._();

  static final NumberFormat _brl = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
    decimalDigits: 2,
  );
  static final NumberFormat _plain = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 2,
  );

  static String format(int cents) => _brl.format(cents / 100);

  static String formatPlain(int cents) => _plain.format(cents / 100);

  static String formatShort(int cents) =>
      cents % 100 == 0 ? _whole.format(cents ~/ 100) : formatPlain(cents);

  static final NumberFormat _whole = NumberFormat.decimalPattern('pt_BR');

  static int? fromReais(num? reais) {
    if (reais == null || reais.isNaN || reais <= 0) return null;
    return (reais * 100).round();
  }

  static int? parse(String input) {
    var s = input.replaceAll(RegExp(r'[^0-9,\.]'), '');
    if (s.isEmpty) return null;
    final lastComma = s.lastIndexOf(',');
    final lastDot = s.lastIndexOf('.');
    if (lastComma > lastDot) {
      s = s.replaceAll('.', '');
      final idx = s.lastIndexOf(',');
      s = '${s.substring(0, idx).replaceAll(',', '')}.${s.substring(idx + 1)}';
    } else if (lastDot > lastComma) {
      final decimals = s.length - lastDot - 1;
      s = s.replaceAll(',', '');
      if (decimals > 2) s = s.replaceAll('.', '');
    }
    final value = double.tryParse(s);
    if (value == null || value <= 0) return null;
    return (value * 100).round();
  }

  static (int, int) splitInstallments(int totalCents, int installments) {
    assert(installments >= 1);
    final each = totalCents ~/ installments;
    final first = totalCents - each * (installments - 1);
    return (each, first);
  }
}
