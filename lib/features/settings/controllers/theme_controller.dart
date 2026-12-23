import 'package:flutter/foundation.dart';

import 'package:clt/features/settings/data/theme_repository.dart';

class ThemeController extends ChangeNotifier {
  ThemeController(this._repository, {this._dark = false});

  final ThemeRepository _repository;
  bool _dark;

  bool get isDark => _dark;

  Future<void> toggle() => setDark(!_dark);

  Future<void> reload() async {
    final dark = await _repository.isDark();
    if (dark == _dark) return;
    _dark = dark;
    notifyListeners();
  }

  Future<void> setDark(bool dark) async {
    if (dark == _dark) return;
    _dark = dark;
    notifyListeners();
    await _repository.setDark(_dark);
  }
}
