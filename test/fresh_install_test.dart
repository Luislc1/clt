import 'dart:io';

import 'package:clt/data/database/app_database.dart';
import 'package:clt/data/repositories/settings_repository.dart';
import 'package:clt/models/ai_config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// O iOS devolve o Keychain na reinstalação. O `main` apaga as chaves quando o banco é novo.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String path;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('clt_fresh_');
    addTearDown(() => dir.delete(recursive: true));
    path = p.join(dir.path, 'clt.db');
  });

  Future<AppDatabase> open() async {
    final db = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
    addTearDown(db.db.close);
    return db;
  }

  test('o banco avisa que acabou de ser criado só na primeira abertura', () async {
    final first = await open();
    expect(first.created, isTrue);
    await first.db.close();

    final again = await open();
    expect(again.created, isFalse);
  });

  test('clearApiKeys apaga a chave de todos os provedores', () async {
    FlutterSecureStorage.setMockInitialValues({
      for (final provider in AiProvider.values) '${provider.id}_api_key': 'chave-antiga',
    });
    final settings = SettingsRepository(await open());

    await settings.clearApiKeys();

    for (final provider in AiProvider.values) {
      expect(await settings.readApiKey(provider), isNull, reason: provider.id);
    }
  });
}
