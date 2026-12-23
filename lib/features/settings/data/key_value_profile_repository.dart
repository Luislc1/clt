import 'package:clt/core/storage/key_value_store.dart';
import 'package:clt/features/settings/data/profile_repository.dart';

class KeyValueProfileRepository implements ProfileRepository {
  const KeyValueProfileRepository(this._store);

  final KeyValueStore _store;

  static const key = 'user_name';

  @override
  Future<String?> userName() => _store.read(key);

  @override
  Future<void> setUserName(String name) {
    final value = name.trim();
    return value.isEmpty ? _store.remove(key) : _store.write(key, value);
  }
}
