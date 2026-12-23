import 'package:clt/core/storage/key_value_store.dart';
import 'package:clt/core/storage/sqlite_key_value_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes/in_memory_key_value_store.dart';
import '../../support/test_database.dart';

void _keyValueStoreContract(String name, Future<KeyValueStore> Function() create) {
  group('$name cumpre o contrato de KeyValueStore', () {
    test('chave ausente devolve nulo', () async {
      // Arrange
      final store = await create();

      // Act
      final value = await store.read('ausente');

      // Assert
      expect(value, isNull);
    });

    test('lê o último valor gravado', () async {
      // Arrange
      final store = await create();
      await store.write('tema', 'claro');

      // Act
      await store.write('tema', 'escuro');

      // Assert
      expect(await store.read('tema'), 'escuro');
    });

    test('remover apaga só a chave pedida', () async {
      // Arrange
      final store = await create();
      await store.write('tema', 'escuro');
      await store.write('nome', 'Ana');

      // Act
      await store.remove('tema');

      // Assert
      expect(await store.read('tema'), isNull);
      expect(await store.read('nome'), 'Ana');
    });
  });
}

void main() {
  _keyValueStoreContract('SqliteKeyValueStore', () async {
    return SqliteKeyValueStore(await openTestDatabase());
  });
  _keyValueStoreContract('InMemoryKeyValueStore', () async => InMemoryKeyValueStore());
}
