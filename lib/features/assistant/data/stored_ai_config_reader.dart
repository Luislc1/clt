import 'package:clt/features/assistant/data/ai_config_reader.dart';
import 'package:clt/features/assistant/data/ai_settings_repository.dart';
import 'package:clt/features/assistant/data/api_key_repository.dart';
import 'package:clt/features/assistant/data/prompt_repository.dart';
import 'package:clt/features/assistant/models/ai_config.dart';

class StoredAiConfigReader implements AiConfigReader {
  const StoredAiConfigReader(this._settings, this._keys, this._prompts);

  final AiSettingsRepository _settings;
  final ApiKeyRepository _keys;
  final PromptRepository _prompts;

  @override
  Future<AiConfig?> read() async {
    final provider = await _settings.provider();
    final key = await _keys.read(provider);
    if (key == null || key.isEmpty) return null;
    return AiConfig(
      provider: provider,
      apiKey: key,
      model: await _settings.model(provider),
      baseUrl: provider.usesBaseUrl ? await _settings.openAiBaseUrl() : null,
      prompts: await _prompts.prompts(),
    );
  }
}
