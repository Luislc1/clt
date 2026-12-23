import 'package:clt/core/storage/key_value_store.dart';
import 'package:clt/features/assistant/data/ai_settings_repository.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';

class KeyValueAiSettingsRepository implements AiSettingsRepository {
  const KeyValueAiSettingsRepository(this._store);

  final KeyValueStore _store;

  static const providerKey = 'ai_provider';
  static const baseUrlKey = 'openai_base_url';

  static String modelKey(AiProvider provider) => '${provider.id}_model';

  @override
  Future<AiProvider> provider() async => AiProvider.fromId(await _store.read(providerKey));

  @override
  Future<void> setProvider(AiProvider provider) => _store.write(providerKey, provider.id);

  @override
  Future<String> model(AiProvider provider) async =>
      (await _store.read(modelKey(provider))) ?? provider.defaultModel;

  @override
  Future<void> setModel(AiProvider provider, String model) =>
      _store.write(modelKey(provider), model.trim());

  @override
  Future<String> openAiBaseUrl() async =>
      (await _store.read(baseUrlKey)) ?? AiProvider.openAiBaseUrl;

  @override
  Future<void> setOpenAiBaseUrl(String url) {
    final value = url.trim();
    return value.isEmpty || value == AiProvider.openAiBaseUrl
        ? _store.remove(baseUrlKey)
        : _store.write(baseUrlKey, value);
  }
}
