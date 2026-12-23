import 'package:clt/features/settings/controllers/profile_controller.dart';
import 'package:clt/features/settings/data/key_value_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  group('ProfileController', () {
    test('carrega o nome salvo', () async {
      // Arrange
      final store = InMemoryKeyValueStore({KeyValueProfileRepository.key: 'Ana'});
      final controller = ProfileController(KeyValueProfileRepository(store));

      // Act
      await controller.load();

      // Assert
      expect(controller.userName, 'Ana');
    });

    test('salva o nome sem espaços nas pontas', () async {
      // Arrange
      final store = InMemoryKeyValueStore();
      final controller = ProfileController(KeyValueProfileRepository(store));

      // Act
      await controller.setUserName('  Ana  ');

      // Assert
      expect(controller.userName, 'Ana');
      expect(store.values[KeyValueProfileRepository.key], 'Ana');
    });

    test('nome vazio apaga o nome salvo', () async {
      // Arrange
      final store = InMemoryKeyValueStore({KeyValueProfileRepository.key: 'Ana'});
      final controller = ProfileController(KeyValueProfileRepository(store));

      // Act
      await controller.setUserName('   ');

      // Assert
      expect(controller.userName, isNull);
      expect(store.values, isEmpty);
    });
  });
}
