import '../models/ai_config.dart';
import '../models/category.dart';
import '../models/entry_draft.dart';
import 'anthropic_service.dart';
import 'gemini_service.dart';
import 'openai_service.dart';

export 'ai/ai_exception.dart';

/// Porta única para a IA: chama o provedor escolhido em Ajustes (Gemini, OpenAI ou
/// compatível, Claude). Todos devolvem o mesmo rascunho validado (RN-10).
class AiService {
  AiService({GeminiService? gemini, OpenAiService? openai, AnthropicService? anthropic})
    : gemini = gemini ?? GeminiService(),
      openai = openai ?? OpenAiService(),
      anthropic = anthropic ?? AnthropicService();

  final GeminiService gemini;
  final OpenAiService openai;
  final AnthropicService anthropic;

  Future<EntryDraft> parseExpense(
    AiConfig config, {
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
  }) => switch (config.provider) {
    AiProvider.gemini => gemini.parseExpense(
      apiKey: config.apiKey,
      model: config.model,
      transcript: transcript,
      today: today,
      categories: categories,
      fixedCosts: fixedCosts,
      prompts: config.prompts,
    ),
    AiProvider.openai => openai.parseExpense(
      apiKey: config.apiKey,
      model: config.model,
      baseUrl: config.baseUrl,
      transcript: transcript,
      today: today,
      categories: categories,
      fixedCosts: fixedCosts,
      prompts: config.prompts,
    ),
    AiProvider.anthropic => anthropic.parseExpense(
      apiKey: config.apiKey,
      model: config.model,
      transcript: transcript,
      today: today,
      categories: categories,
      fixedCosts: fixedCosts,
      prompts: config.prompts,
    ),
  };

  /// Testa a chave antes de salvar (RF-01). Chave inválida ou sem créditos lança AiException.
  Future<void> testKey(AiProvider provider, String apiKey, {String? model, String? baseUrl}) =>
      switch (provider) {
        AiProvider.gemini => gemini.testKey(apiKey, model: model),
        AiProvider.openai => openai.testKey(apiKey, baseUrl: baseUrl),
        AiProvider.anthropic => anthropic.testKey(apiKey, model: model),
      };
}
