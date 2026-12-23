import 'package:clt/core/storage/key_value_store.dart';
import 'package:clt/features/settings/data/theme_repository.dart';

class KeyValueThemeRepository implements ThemeRepository {
  const KeyValueThemeRepository(this._store);

  final KeyValueStore _store;

  static const key = 'theme';

  @override
  Future<bool> isDark() async => (await _store.read(key)) == 'dark';

  @override
  Future<void> setDark(bool dark) => _store.write(key, dark ? 'dark' : 'light');
}
