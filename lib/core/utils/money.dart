import 'package:intl/intl.dart';

/// Dinheiro é sempre guardado em centavos inteiros (RN-01).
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

  /// 4590 -> "R$ 45,90"
  static String format(int cents) => _brl.format(cents / 100);

  /// 4590 -> "45,90" (para campos de texto)
  static String formatPlain(int cents) => _plain.format(cents / 100);

  /// Sem "R$" e sem centavos quando redondo: "22.000", "1.376,68" (cartões pequenos).
  static String formatShort(int cents) =>
      cents % 100 == 0 ? _whole.format(cents ~/ 100) : formatPlain(cents);

  static final NumberFormat _whole = NumberFormat.decimalPattern('pt_BR');

  /// Valor em reais vindo da IA (ex.: 182.3) -> 18230
  static int? fromReais(num? reais) {
    if (reais == null || reais.isNaN || reais <= 0) return null;
    return (reais * 100).round();
  }

  /// Texto digitado pelo usuário ("1.234,56", "45,9", "45.90", "R$ 12") -> centavos.
  static int? parse(String input) {
    var s = input.replaceAll(RegExp(r'[^0-9,\.]'), '');
    if (s.isEmpty) return null;
    final lastComma = s.lastIndexOf(',');
    final lastDot = s.lastIndexOf('.');
    if (lastComma > lastDot) {
      // vírgula é o separador decimal (padrão BR): "1.234,56"
      s = s.replaceAll('.', '');
      final idx = s.lastIndexOf(',');
      s = '${s.substring(0, idx).replaceAll(',', '')}.${s.substring(idx + 1)}';
    } else if (lastDot > lastComma) {
      // ponto como decimal só se tiver 1 ou 2 casas depois dele
      final decimals = s.length - lastDot - 1;
      s = s.replaceAll(',', '');
      if (decimals > 2) s = s.replaceAll('.', '');
    }
    final value = double.tryParse(s);
    if (value == null || value <= 0) return null;
    return (value * 100).round();
  }

  /// Divide o total em parcelas. A diferença do arredondamento vai para a 1ª (RN-06).
  /// Retorna (valorDaParcela, valorDaPrimeiraParcela).
  static (int, int) splitInstallments(int totalCents, int installments) {
    assert(installments >= 1);
    final each = totalCents ~/ installments;
    final first = totalCents - each * (installments - 1);
    return (each, first);
  }
}
