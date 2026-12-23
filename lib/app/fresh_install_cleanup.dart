import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/assistant/data/api_key_repository.dart';

class FreshInstallCleanup {
  const FreshInstallCleanup(this._keys);

  final ApiKeyRepository _keys;

  Future<void> run(AppDatabase database) async {
    if (database.created) await _keys.clear();
  }
}
