import 'package:clt/features/assistant/models/ai_provider.dart';

abstract interface class ApiKeyRepository {
  Future<String?> read(AiProvider provider);

  Future<void> save(AiProvider provider, String key);

  Future<void> delete(AiProvider provider);

  Future<void> clear();
}
