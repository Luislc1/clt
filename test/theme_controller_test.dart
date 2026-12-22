import 'package:clt/controllers/theme_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/data/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Settings extends Fake implements SettingsRepository {
  final saved = <bool>[];

  @override
  Future<void> setDarkTheme(bool dark) async => saved.add(dark);
}

void main() {
  test('claro por padrão; o botão alterna e salva a escolha', () async {
    final settings = _Settings();
    final c = ThemeController(settings);
    expect(c.isDark, isFalse);

    await c.toggle();
    expect(c.isDark, isTrue);
    await c.toggle();
    expect(c.isDark, isFalse);
    expect(settings.saved, [true, false]);
  });

  test('começa no tema salvo', () {
    expect(ThemeController(_Settings(), dark: true).isDark, isTrue);
  });

  test('cada tema leva a própria paleta; microfone vermelho ao gravar nos dois', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();
    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, const Color(0xFFF4F6F1)); // Fundo do mídia kit v2
    expect(dark.scaffoldBackgroundColor, const Color(0xFF050505)); // black piano
    expect(light.extension<AppPalette>(), AppPalette.light);
    expect(dark.extension<AppPalette>(), AppPalette.dark);
    for (final p in [AppPalette.light, AppPalette.dark]) {
      final red = p.record;
      expect((red.r * 255).round(), greaterThan(200));
      expect((red.g * 255).round(), lessThan(80));
    }
  });
}
