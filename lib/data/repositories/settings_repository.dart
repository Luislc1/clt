import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/ai_config.dart';
import '../../services/expense_prompt.dart';
import '../database/app_database.dart';

/// Preferências do app. As chaves da API ficam SÓ no armazenamento seguro (RF-01, RNF-03).
class SettingsRepository {
  SettingsRepository(AppDatabase database, {FlutterSecureStorage? secure})
    : _db = database.db,
      _secure = secure ?? const FlutterSecureStorage();

  final Database _db;
  final FlutterSecureStorage _secure;

  static const _providerKey = 'ai_provider';
  static const _baseUrlKey = 'openai_base_url';
  static const _promptSystemKey = 'prompt_system';
  static const _promptInputKey = 'prompt_input';
  static const _promptOutputKey = 'prompt_output';

  /// Só deste aparelho: o backup não leva nem traz.
  static const onboardingKey = 'onboarding_done';
  static const _onboardingKey = onboardingKey;
  static const _themeKey = 'theme';
  static const _userNameKey = 'user_name';

  /// Chave de cada provedor no armazenamento seguro. A do Gemini mantém o nome antigo.
  static String _apiKeyKey(AiProvider p) => '${p.id}_api_key';

  /// Modelo de cada provedor no SQLite. O do Gemini mantém o nome antigo.
  static String _modelKey(AiProvider p) => '${p.id}_model';

  // ---- provedor ----
  Future<AiProvider> provider() async => AiProvider.fromId(await _get(_providerKey));
  Future<void> setProvider(AiProvider p) => _set(_providerKey, p.id);

  // ---- chave da API (secure storage, uma por provedor) ----
  Future<String?> readApiKey(AiProvider p) => _secure.read(key: _apiKeyKey(p));
  Future<void> saveApiKey(AiProvider p, String key) =>
      _secure.write(key: _apiKeyKey(p), value: key.trim());
  Future<void> deleteApiKey(AiProvider p) => _secure.delete(key: _apiKeyKey(p));

  /// Apaga todas as chaves. O iOS guarda o Keychain mesmo depois de o app ser apagado e o
  /// devolve na reinstalação (inclusive pelo TestFlight). Numa instalação nova, nada deve vir.
  Future<void> clearApiKeys() => _secure.deleteAll();

  // ---- modelo e endereço (SQLite) ----
  Future<String> model(AiProvider p) async => (await _get(_modelKey(p))) ?? p.defaultModel;
  Future<void> setModel(AiProvider p, String model) => _set(_modelKey(p), model.trim());

  /// Endereço da API compatível com OpenAI (OpenRouter, Groq, Ollama...).
  Future<String> openAiBaseUrl() async => (await _get(_baseUrlKey)) ?? AiProvider.openAiBaseUrl;
  Future<void> setOpenAiBaseUrl(String url) {
    final v = url.trim();
    return v.isEmpty || v == AiProvider.openAiBaseUrl ? _delete(_baseUrlKey) : _set(_baseUrlKey, v);
  }

  // ---- textos do agente (null = padrão do app) ----
  Future<PromptTemplates> prompts() async => PromptTemplates(
    system: await _get(_promptSystemKey),
    input: await _get(_promptInputKey),
    output: await _get(_promptOutputKey),
  );

  /// Salva os três textos. Vazio ou igual ao padrão volta ao padrão.
  Future<void> setPrompts({String? system, String? input, String? output}) async {
    Future<void> put(String key, String? value, String fallback) {
      final v = value?.trim();
      return (v == null || v.isEmpty || v == fallback.trim()) ? _delete(key) : _set(key, v);
    }

    await put(_promptSystemKey, system, ExpensePrompt.defaultSystemTemplate);
    await put(_promptInputKey, input, ExpensePrompt.defaultInputTemplate);
    await put(_promptOutputKey, output, ExpensePrompt.defaultOutputTemplate);
  }

  /// Tudo o que a voz precisa para chamar a IA escolhida, ou null se falta a chave.
  Future<AiConfig?> aiConfig() async {
    final p = await provider();
    final key = await readApiKey(p);
    if (key == null || key.isEmpty) return null;
    return AiConfig(
      provider: p,
      apiKey: key,
      model: await model(p),
      baseUrl: p == AiProvider.openai ? await openAiBaseUrl() : null,
      prompts: await prompts(),
    );
  }

  /// true depois que o usuário salvou a chave ou tocou em "Configurar depois".
  Future<bool> onboardingDone() async => (await _get(_onboardingKey)) == '1';
  Future<void> setOnboardingDone() => _set(_onboardingKey, '1');

  /// Tema escolhido pelo usuário. Padrão: claro.
  Future<bool> darkTheme() async => (await _get(_themeKey)) == 'dark';
  Future<void> setDarkTheme(bool dark) => _set(_themeKey, dark ? 'dark' : 'light');

  /// Nome para a saudação da tela inicial ("Boa tarde, Luis"). Vazio remove.
  Future<String?> userName() => _get(_userNameKey);
  Future<void> setUserName(String name) {
    final v = name.trim();
    return v.isEmpty ? _delete(_userNameKey) : _set(_userNameKey, v);
  }

  Future<String?> _get(String key) async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> _delete(String key) => _db.delete('settings', where: 'key = ?', whereArgs: [key]);

  Future<void> _set(String key, String value) => _db.insert('settings', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}
