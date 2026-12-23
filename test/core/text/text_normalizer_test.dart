import 'package:clt/core/text/text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TextNormalizer.fold', () {
    test('tira acentos e deixa tudo minúsculo', () {
      // Arrange
      const text = 'Conta de ÁGUA, Pão e Ação';

      // Act
      final folded = TextNormalizer.fold(text);

      // Assert
      expect(folded, 'conta de agua, pao e acao');
    });
  });
}
