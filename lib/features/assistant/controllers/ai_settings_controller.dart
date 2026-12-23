import 'package:flutter/foundation.dart';

import 'package:clt/features/assistant/data/ai_settings_repository.dart';
import 'package:clt/features/assistant/data/api_key_repository.dart';
import 'package:clt/features/assistant/data/onboarding_repository.dart';
import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/ai_key_tester.dart';

class AiSettingsController extends ChangeNotifier {
  AiSettingsController(this._settings, this._keys, this._onboarding, this._tester);

  final AiSettingsRepository _settings;
  final ApiKeyRepository _keys;
  final OnboardingRepository _onboarding;
  final AiKeyTester _tester;

  static const _visibleKeyChars = 4;

  bool loaded = false;
  bool onboardingDone = false;
  AiProvider provider = AiProvider.gemini;
  Map<AiProvider, String> keySuffixes = const {};
  Map<AiProvider, String> models = const {};
  String baseUrl = AiProvider.openAiBaseUrl;
  bool saving = false;
  String? errorMessage;

  bool hasKeyFor(AiProvider p) => keySuffixes.containsKey(p);

  bool get hasKey => hasKeyFor(provider);

  String? get keySuffix => keySuffixes[provider];

  String get model => models[provider] ?? provider.defaultModel;

  Future<void> load() async {
    provider = await _settings.provider();
    final suffixes = <AiProvider, String>{};
    final providerModels = <AiProvider, String>{};
    for (final p in AiProvider.values) {
      final key = await _keys.read(p);
      if (key != null && key.isNotEmpty) suffixes[p] = _suffixOf(key);
      providerModels[p] = await _settings.model(p);
    }
    keySuffixes = suffixes;
    models = providerModels;
    baseUrl = await _settings.openAiBaseUrl();
    onboardingDone = await _onboarding.isDone();
    loaded = true;
    notifyListeners();
  }

  Future<void> skipOnboarding() async {
    await _onboarding.markDone();
    onboardingDone = true;
    notifyListeners();
  }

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
      final url = p.usesBaseUrl ? (newBaseUrl ?? baseUrl) : null;
      await _tester.testKey(
        AiConfig(provider: p, apiKey: key, model: models[p] ?? p.defaultModel, baseUrl: url),
      );
      await _keys.save(p, key);
      if (url != null) await _settings.setOpenAiBaseUrl(url);
      await _settings.setProvider(p);
      await _onboarding.markDone();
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
    await _keys.delete(p ?? provider);
    await load();
  }

  Future<void> setModel(String value) async {
    final trimmed = value.trim();
    final chosen = trimmed.isEmpty ? provider.defaultModel : trimmed;
    await _settings.setModel(provider, chosen);
    models = {...models, provider: chosen};
    notifyListeners();
  }

  Future<void> setBaseUrl(String value) async {
    await _settings.setOpenAiBaseUrl(value);
    baseUrl = await _settings.openAiBaseUrl();
    notifyListeners();
  }

  static String _suffixOf(String key) =>
      key.length >= _visibleKeyChars ? key.substring(key.length - _visibleKeyChars) : '';
}
