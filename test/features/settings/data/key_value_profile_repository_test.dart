import 'package:clt/features/settings/data/key_value_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  group('KeyValueProfileRepository', () {
    test('salva o nome sem espaços nas pontas', () async {
      // Arrange
      final repository = KeyValueProfileRepository(InMemoryKeyValueStore());

      // Act
      await repository.setUserName('  Ana  ');

      // Assert
      expect(await repository.userName(), 'Ana');
    });

    test('nome em branco apaga o nome salvo', () async {
      // Arrange
      final store = InMemoryKeyValueStore({KeyValueProfileRepository.key: 'Ana'});
      final repository = KeyValueProfileRepository(store);

      // Act
      await repository.setUserName('   ');

      // Assert
      expect(await repository.userName(), isNull);
      expect(store.values, isEmpty);
    });
  });
}
