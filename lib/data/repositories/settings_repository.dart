import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

/// Preferências do app. A chave da API fica SÓ no armazenamento seguro (RF-01, RNF-03).
class SettingsRepository {
  SettingsRepository(AppDatabase database, {FlutterSecureStorage? secure})
    : _db = database.db,
      _secure = secure ?? const FlutterSecureStorage();

  final Database _db;
  final FlutterSecureStorage _secure;

  static const _apiKeyKey = 'gemini_api_key';
  static const _modelKey = 'gemini_model';
  static const _onboardingKey = 'onboarding_done';
  static const _themeKey = 'theme';
  static const defaultModel = 'gemini-3.5-flash-lite';

  // ---- chave da API (secure storage) ----
  Future<String?> readApiKey() => _secure.read(key: _apiKeyKey);
  Future<void> saveApiKey(String key) => _secure.write(key: _apiKeyKey, value: key.trim());
  Future<void> deleteApiKey() => _secure.delete(key: _apiKeyKey);

  // ---- preferências comuns (SQLite) ----
  Future<String> model() async => (await _get(_modelKey)) ?? defaultModel;
  Future<void> setModel(String model) => _set(_modelKey, model.trim());

  /// true depois que o usuário salvou a chave ou tocou em "Configurar depois".
  Future<bool> onboardingDone() async => (await _get(_onboardingKey)) == '1';
  Future<void> setOnboardingDone() => _set(_onboardingKey, '1');

  /// Tema escolhido pelo usuário. Padrão: claro.
  Future<bool> darkTheme() async => (await _get(_themeKey)) == 'dark';
  Future<void> setDarkTheme(bool dark) => _set(_themeKey, dark ? 'dark' : 'light');

  Future<String?> _get(String key) async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> _set(String key, String value) => _db.insert('settings', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}
