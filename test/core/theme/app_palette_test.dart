import 'package:clt/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const light = AppPalette.light;
  const dark = AppPalette.dark;

  group('AppPalette tons de categoria', () {
    for (final palette in [light, dark]) {
      test('cada categoria tem um tom forte diferente', () {
        // Arrange
        final tones = palette.tones;

        // Act
        final strong = tones.map((t) => t.strong).toSet();

        // Assert
        expect(tones, hasLength(AppPalette.toneSlugs.length));
        expect(strong, hasLength(tones.length));
      });
    }

    final fixedColors = {
      'moradia': const Color(0xFF6C4BE3),
      'alimentacao': const Color(0xFFFF8A00),
      'transporte': const Color(0xFF2F80ED),
    };

    for (final MapEntry(key: slug, value: color) in fixedColors.entries) {
      test('$slug usa a cor da marca', () {
        // Arrange
        final category = slug;

        // Act
        final result = light.categoryColor(category);

        // Assert
        expect(result, color);
      });
    }

    test('alimentação e mercado têm cores diferentes', () {
      // Arrange
      const slugs = ('alimentacao', 'mercado');

      // Act
      final food = light.categoryColor(slugs.$1);
      final market = light.categoryColor(slugs.$2);

      // Assert
      expect(food, isNot(market));
      expect(light.tone('mercado').tint, const Color(0xFFE1F5EA));
    });

    for (final slug in ['minha_categoria', null]) {
      test('categoria "$slug" usa o tom de Outro', () {
        // Arrange
        final category = slug;

        // Act
        final tone = light.tone(category);

        // Assert
        expect(tone, light.tone('outro'));
      });
    }

    test('receitas compartilham o mesmo tom', () {
      // Arrange
      const salary = 'salario';

      // Act
      final tone = light.tone(salary);

      // Assert
      expect(tone, light.tone('renda_extra'));
    });

    test('o tema escuro tem fundos próprios para as categorias', () {
      // Arrange
      const slug = 'transporte';

      // Act
      final darkTint = dark.tone(slug).tint;

      // Assert
      expect(darkTint, isNot(light.tone(slug).tint));
    });
  });
}
