import 'package:clt/features/settings/data/key_value_theme_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  group('KeyValueThemeRepository', () {
    test('sem escolha salva o tema é o claro', () async {
      // Arrange
      final repository = KeyValueThemeRepository(InMemoryKeyValueStore());

      // Act
      final dark = await repository.isDark();

      // Assert
      expect(dark, isFalse);
    });

    test('guarda a escolha do tema escuro e volta para o claro', () async {
      // Arrange
      final store = InMemoryKeyValueStore();
      final repository = KeyValueThemeRepository(store);
      await repository.setDark(true);
      final afterDark = await repository.isDark();

      // Act
      await repository.setDark(false);

      // Assert
      expect(afterDark, isTrue);
      expect(await repository.isDark(), isFalse);
      expect(store.values, {KeyValueThemeRepository.key: 'light'});
    });
  });
}
