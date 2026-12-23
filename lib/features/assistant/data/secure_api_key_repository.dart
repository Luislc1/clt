import 'package:clt/core/storage/secret_store.dart';
import 'package:clt/features/assistant/data/api_key_repository.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';

class SecureApiKeyRepository implements ApiKeyRepository {
  const SecureApiKeyRepository(this._store);

  final SecretStore _store;

  static String keyOf(AiProvider provider) => '${provider.id}_api_key';

  @override
  Future<String?> read(AiProvider provider) => _store.read(keyOf(provider));

  @override
  Future<void> save(AiProvider provider, String key) => _store.write(keyOf(provider), key.trim());

  @override
  Future<void> delete(AiProvider provider) => _store.remove(keyOf(provider));

  @override
  Future<void> clear() => _store.clear();
}
