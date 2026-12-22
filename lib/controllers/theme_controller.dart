import 'package:flutter/foundation.dart';

import '../data/repositories/settings_repository.dart';

/// Tema claro (padrão) ou escuro ("black piano"), escolhido em Ajustes → Aparência.
class ThemeController extends ChangeNotifier {
  /// [_dark] vem lido antes do primeiro quadro (main.dart), para não piscar o tema errado.
  ThemeController(this._settings, {this._dark = false});

  final SettingsRepository _settings;
  bool _dark;

  bool get isDark => _dark;

  Future<void> toggle() => setDark(!_dark);

  /// Relê o tema salvo (depois de importar um backup).
  Future<void> reload() async {
    final dark = await _settings.darkTheme();
    if (dark == _dark) return;
    _dark = dark;
    notifyListeners();
  }

  /// Ajustes → Aparência: Claro ou Escuro.
  Future<void> setDark(bool dark) async {
    if (dark == _dark) return;
    _dark = dark;
    notifyListeners();
    await _settings.setDarkTheme(_dark);
  }
}
