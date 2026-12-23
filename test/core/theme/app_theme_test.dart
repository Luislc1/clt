import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppTheme', () {
    test('tema claro usa a paleta clara', () {
      // Arrange
      final theme = AppTheme.light();

      // Act
      final palette = theme.extension<AppPalette>();

      // Assert
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF4F6F1));
      expect(palette, AppPalette.light);
    });

    test('tema escuro usa a paleta escura', () {
      // Arrange
      final theme = AppTheme.dark();

      // Act
      final palette = theme.extension<AppPalette>();

      // Assert
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF050505));
      expect(palette, AppPalette.dark);
    });

    for (final palette in [AppPalette.light, AppPalette.dark]) {
      test(
        'microfone gravando é vermelho em ${palette == AppPalette.light ? 'claro' : 'escuro'}',
        () {
          // Arrange
          final colors = palette;

          // Act
          final red = colors.record;

          // Assert
          expect((red.r * 255).round(), greaterThan(200));
          expect((red.g * 255).round(), lessThan(80));
        },
      );
    }
  });
}
