import 'package:flutter/foundation.dart';

import '../data/repositories/settings_repository.dart';
import '../models/ai_config.dart';
import '../services/ai_service.dart';

/// IA que interpreta a fala: provedor, chave e modelo de cada um, endereço da API
/// compatível com OpenAI e os textos do agente (RF-01, RF-14).
class SettingsController extends ChangeNotifier {
  SettingsController(this._settings, this._ai);

  final SettingsRepository _settings;
  final AiService _ai;

  bool loaded = false;
  bool onboardingDone = false;

  /// Provedor usado na voz.
  AiProvider provider = AiProvider.gemini;

  /// Só os 4 últimos caracteres da chave de cada provedor que tem chave.
  Map<AiProvider, String> keySuffixes = const {};
  Map<AiProvider, String> models = const {};
  String baseUrl = AiProvider.openAiBaseUrl;
  PromptTemplates prompts = PromptTemplates.none;

  /// Nome da saudação na tela inicial ("Boa tarde, Luis"). Nulo: só "Boa tarde".
  String? userName;

  bool saving = false;
  String? errorMessage;

  bool hasKeyFor(AiProvider p) => keySuffixes.containsKey(p);
  bool get hasKey => hasKeyFor(provider);
  String? get keySuffix => keySuffixes[provider];
  String get model => models[provider] ?? provider.defaultModel;

  Future<void> load() async {
    provider = await _settings.provider();
    final suffixes = <AiProvider, String>{};
    final m = <AiProvider, String>{};
    for (final p in AiProvider.values) {
      final key = await _settings.readApiKey(p);
      if (key != null && key.isNotEmpty) {
        suffixes[p] = key.length >= 4 ? key.substring(key.length - 4) : '';
      }
      m[p] = await _settings.model(p);
    }
    keySuffixes = suffixes;
    models = m;
    baseUrl = await _settings.openAiBaseUrl();
    prompts = await _settings.prompts();
    onboardingDone = await _settings.onboardingDone();
    userName = await _settings.userName();
    loaded = true;
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    await _settings.setUserName(name);
    final v = name.trim();
    userName = v.isEmpty ? null : v;
    notifyListeners();
  }

  /// "Configurar depois": o app abre direto na tela inicial nas próximas vezes.
  Future<void> skipOnboarding() async {
    await _settings.setOnboardingDone();
    onboardingDone = true;
    notifyListeners();
  }

  /// Passa a usar outro provedor na voz (a chave dele pode ainda não existir).
  Future<void> setProvider(AiProvider p) async {
    if (p == provider) return;
    await _settings.setProvider(p);
    provider = p;
    errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    notifyListeners();
  }

  /// Testa antes de salvar; chave inválida não é salva. Salvar a chave de um provedor
  /// também passa a usar esse provedor. [newBaseUrl] só vale para OpenAI compatível.
  Future<bool> saveKey(String rawKey, {AiProvider? forProvider, String? newBaseUrl}) async {
    final p = forProvider ?? provider;
    final key = rawKey.trim();
    if (key.isEmpty) {
      errorMessage = p.keyHint;
      notifyListeners();
      return false;
    }
    saving = true;
    errorMessage = null;
    notifyListeners();
    try {
      final url = p == AiProvider.openai ? (newBaseUrl ?? baseUrl) : null;
      await _ai.testKey(p, key, model: models[p] ?? p.defaultModel, baseUrl: url);
      await _settings.saveApiKey(p, key);
      if (url != null) await _settings.setOpenAiBaseUrl(url);
      await _settings.setProvider(p);
      await _settings.setOnboardingDone();
      await load();
      return true;
    } on AiException catch (e) {
      errorMessage = e.detail == null ? e.userMessage : '${e.userMessage}\n${e.detail}';
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> removeKey([AiProvider? p]) async {
    await _settings.deleteApiKey(p ?? provider);
    await load();
  }

  /// Modelo do provedor atual. Vazio volta ao padrão.
  Future<void> setModel(String value) async {
    final v = value.trim();
    await _settings.setModel(provider, v.isEmpty ? provider.defaultModel : v);
    models = {...models, provider: v.isEmpty ? provider.defaultModel : v};
    notifyListeners();
  }

  Future<void> setBaseUrl(String value) async {
    await _settings.setOpenAiBaseUrl(value);
    baseUrl = await _settings.openAiBaseUrl();
    notifyListeners();
  }

  /// Salva os textos do agente. Vazio ou igual ao padrão volta ao padrão.
  Future<void> savePrompts({
    required String system,
    required String input,
    required String output,
  }) async {
    await _settings.setPrompts(system: system, input: input, output: output);
    prompts = await _settings.prompts();
    notifyListeners();
  }
}
