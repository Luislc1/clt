import 'package:clt/app/fresh_install_cleanup.dart';
import 'package:clt/core/database/app_database.dart';
import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fakes/in_memory_secret_store.dart';
import '../support/test_database.dart';

void main() {
  late InMemorySecretStore secrets;
  late FreshInstallCleanup cleanup;

  setUp(() {
    secrets = InMemorySecretStore({
      for (final provider in AiProvider.values) SecureApiKeyRepository.keyOf(provider): 'antiga',
    });
    cleanup = FreshInstallCleanup(SecureApiKeyRepository(secrets));
  });

  group('FreshInstallCleanup', () {
    test('banco recém-criado apaga as chaves que sobraram de outra instalação', () async {
      // Arrange
      final database = await openTestDatabase();

      // Act
      await cleanup.run(database);

      // Assert
      expect(database.created, isTrue);
      expect(secrets.values, isEmpty);
    });

    test('banco que já existia mantém as chaves', () async {
      // Arrange
      final path = await testDatabasePath();
      final first = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
      await first.db.close();
      final reopened = await AppDatabase.openAt(path, factory: databaseFactoryFfiNoIsolate);
      addTearDown(reopened.db.close);

      // Act
      await cleanup.run(reopened);

      // Assert
      expect(reopened.created, isFalse);
      expect(secrets.values, hasLength(AiProvider.values.length));
    });
  });
}
