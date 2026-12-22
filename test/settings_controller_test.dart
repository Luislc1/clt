import 'package:clt/controllers/settings_controller.dart';
import 'package:clt/data/repositories/settings_repository.dart';
import 'package:clt/models/ai_config.dart';
import 'package:clt/services/ai_service.dart';
import 'package:clt/services/expense_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

/// Preferências e chaves em memória (no app, as chaves vão para o armazenamento seguro).
class _Settings extends Fake implements SettingsRepository {
  AiProvider current = AiProvider.gemini;
  final keys = <AiProvider, String>{};
  final modelsBy = <AiProvider, String>{};
  String? url;
  PromptTemplates saved = PromptTemplates.none;

  @override
  Future<AiProvider> provider() async => current;
  @override
  Future<void> setProvider(AiProvider p) async => current = p;
  @override
  Future<String?> readApiKey(AiProvider p) async => keys[p];
  @override
  Future<void> saveApiKey(AiProvider p, String key) async => keys[p] = key;
  @override
  Future<void> deleteApiKey(AiProvider p) async => keys.remove(p);
  @override
  Future<String> model(AiProvider p) async => modelsBy[p] ?? p.defaultModel;
  @override
  Future<void> setModel(AiProvider p, String model) async => modelsBy[p] = model;
  @override
  Future<String> openAiBaseUrl() async => url ?? AiProvider.openAiBaseUrl;
  @override
  Future<void> setOpenAiBaseUrl(String u) async => url = u;
  @override
  Future<PromptTemplates> prompts() async => saved;
  @override
  Future<void> setPrompts({String? system, String? input, String? output}) async {
    String? keep(String? v, String fallback) => (v == null || v.trim() == fallback) ? null : v;
    saved = PromptTemplates(
      system: keep(system, ExpensePrompt.defaultSystemTemplate),
      input: keep(input, ExpensePrompt.defaultInputTemplate),
      output: keep(output, ExpensePrompt.defaultOutputTemplate),
    );
  }

  @override
  Future<bool> onboardingDone() async => true;
  @override
  Future<void> setOnboardingDone() async {}
  @override
  Future<String?> userName() async => null;
}

class _Ai extends Fake implements AiService {
  final tested = <String>[];
  bool reject = false;

  @override
  Future<void> testKey(AiProvider provider, String apiKey, {String? model, String? baseUrl}) async {
    tested.add('${provider.id}|$model|$baseUrl');
    if (reject) throw const AiException('Chave da API inválida', isAuthError: true);
  }
}

void main() {
  test('cada provedor tem a sua chave; salvar uma passa a usar aquele provedor', () async {
    final settings = _Settings()..keys[AiProvider.gemini] = 'AIza-gemini-1111';
    final ai = _Ai();
    final c = SettingsController(settings, ai);
    await c.load();
    expect(c.provider, AiProvider.gemini);
    expect(c.keySuffix, '1111');

    final ok = await c.saveKey(' sk-ant-2222 ', forProvider: AiProvider.anthropic);
    expect(ok, isTrue);
    expect(ai.tested.single, 'anthropic|claude-opus-5-5|null');
    expect(c.provider, AiProvider.anthropic);
    expect(c.keySuffix, '2222');
    expect(c.hasKeyFor(AiProvider.gemini), isTrue); // a do Gemini continua lá
    expect(settings.keys[AiProvider.anthropic], 'sk-ant-2222');
  });

  test('chave recusada no teste não é salva', () async {
    final settings = _Settings();
    final c = SettingsController(settings, _Ai()..reject = true);
    await c.load();
    expect(await c.saveKey('ruim', forProvider: AiProvider.openai), isFalse);
    expect(settings.keys, isEmpty);
    expect(c.errorMessage, contains('inválida'));
    expect(c.provider, AiProvider.gemini);
  });

  test('OpenAI compatível testa e salva o endereço junto', () async {
    final settings = _Settings();
    final ai = _Ai();
    final c = SettingsController(settings, ai);
    await c.load();
    await c.saveKey(
      'gsk-3333',
      forProvider: AiProvider.openai,
      newBaseUrl: 'https://api.groq.com/openai/v1',
    );
    expect(ai.tested.single, 'openai|gpt-6-luna|https://api.groq.com/openai/v1');
    expect(c.baseUrl, 'https://api.groq.com/openai/v1');
  });

  test('modelo é por provedor; vazio volta ao padrão', () async {
    final c = SettingsController(_Settings(), _Ai());
    await c.load();
    await c.setModel('gemini-3.5-pro');
    await c.setProvider(AiProvider.anthropic);
    expect(c.model, 'claude-opus-5-5');
    await c.setModel('claude-haiku-5-5');
    await c.setProvider(AiProvider.gemini);
    expect(c.model, 'gemini-3.5-pro');
    await c.setModel('  ');
    expect(c.model, 'gemini-3.5-flash-lite');
  });

  test('prompt: igual ao padrão continua padrão; texto novo vira personalizado', () async {
    final c = SettingsController(_Settings(), _Ai());
    await c.load();
    await c.savePrompts(
      system: ExpensePrompt.defaultSystemTemplate,
      input: ExpensePrompt.defaultInputTemplate,
      output: ExpensePrompt.defaultOutputTemplate,
    );
    expect(c.prompts.isDefault, isTrue);
    await c.savePrompts(
      system: ExpensePrompt.defaultSystemTemplate,
      input: 'Frase: {frase}',
      output: ExpensePrompt.defaultOutputTemplate,
    );
    expect(c.prompts.input, 'Frase: {frase}');
    expect(c.prompts.system, isNull);
  });
}
