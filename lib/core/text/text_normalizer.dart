abstract final class TextNormalizer {
  static const _accented = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  static const _plain = 'aaaaaeeeeiiiiooooouuuucn';

  static String fold(String text) {
    final buffer = StringBuffer();
    for (final char in text.toLowerCase().split('')) {
      final index = _accented.indexOf(char);
      buffer.write(index >= 0 ? _plain[index] : char);
    }
    return buffer.toString();
  }
}
