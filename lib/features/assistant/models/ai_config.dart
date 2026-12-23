import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/prompt_templates.dart';

class AiConfig {
  const AiConfig({
    required this.provider,
    required this.apiKey,
    required this.model,
    this.baseUrl,
    this.prompts = PromptTemplates.none,
  });

  final AiProvider provider;
  final String apiKey;
  final String model;
  final String? baseUrl;
  final PromptTemplates prompts;

  @override
  String toString() => 'AiConfig(${provider.id}, $model)';
}
