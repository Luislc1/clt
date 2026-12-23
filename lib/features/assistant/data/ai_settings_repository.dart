import 'package:clt/features/assistant/models/ai_provider.dart';

abstract interface class AiSettingsRepository {
  Future<AiProvider> provider();

  Future<void> setProvider(AiProvider provider);

  Future<String> model(AiProvider provider);

  Future<void> setModel(AiProvider provider, String model);

  Future<String> openAiBaseUrl();

  Future<void> setOpenAiBaseUrl(String url);
}
