import 'package:flutter/foundation.dart';

import '../data/repositories/settings_repository.dart';
import '../services/gemini_service.dart';

/// Chave da API e modelo do Gemini (RF-01).
class SettingsController extends ChangeNotifier {
  SettingsController(this._settings, this._gemini);

  final SettingsRepository _settings;
  final GeminiService _gemini;

  /// Modelo usado quando o usuário não escolheu outro.
  static const defaultModel = SettingsRepository.defaultModel;

  bool loaded = false;
  bool onboardingDone = false;
  bool hasKey = false;
  String? keySuffix; // só os 4 últimos caracteres
  String model = SettingsRepository.defaultModel;
  bool saving = false;
  String? errorMessage;

  Future<void> load() async {
    final key = await _settings.readApiKey();
    hasKey = key != null && key.isNotEmpty;
    keySuffix = hasKey && key!.length >= 4 ? key.substring(key.length - 4) : null;
    model = await _settings.model();
    onboardingDone = await _settings.onboardingDone();
    loaded = true;
    notifyListeners();
  }

  /// "Configurar depois": o app abre direto na tela inicial nas próximas vezes.
  Future<void> skipOnboarding() async {
    await _settings.setOnboardingDone();
    onboardingDone = true;
    notifyListeners();
  }

  /// Testa antes de salvar. Chave inválida não é salva.
  Future<bool> saveKey(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      errorMessage = 'Cole a chave gerada no Google AI Studio.';
      notifyListeners();
      return false;
    }
    saving = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _gemini.testKey(key, model: model);
      await _settings.saveApiKey(key);
      await _settings.setOnboardingDone();
      await load();
      return true;
    } on GeminiException catch (e) {
      errorMessage = e.detail == null ? e.userMessage : '${e.userMessage}\n${e.detail}';
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Future<void> removeKey() async {
    await _settings.deleteApiKey();
    await load();
  }

  Future<void> setModel(String value) async {
    final v = value.trim();
    if (v.isEmpty) return;
    await _settings.setModel(v);
    model = v;
    notifyListeners();
  }
}
