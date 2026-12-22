import 'package:flutter/foundation.dart';

import '../data/repositories/settings_repository.dart';

/// Tema claro (padrão) ou escuro, trocado pelo botão no topo da tela inicial.
class ThemeController extends ChangeNotifier {
  /// [_dark] vem lido antes do primeiro quadro (main.dart), para não piscar o tema errado.
  ThemeController(this._settings, {this._dark = false});

  final SettingsRepository _settings;
  bool _dark;

  bool get isDark => _dark;

  Future<void> toggle() async {
    _dark = !_dark;
    notifyListeners();
    await _settings.setDarkTheme(_dark);
  }
}
