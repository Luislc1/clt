import 'package:clt/features/settings/controllers/theme_controller.dart';
import 'package:clt/features/settings/data/key_value_theme_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/in_memory_key_value_store.dart';

void main() {
  late InMemoryKeyValueStore store;
  late KeyValueThemeRepository repository;

  setUp(() {
    store = InMemoryKeyValueStore();
    repository = KeyValueThemeRepository(store);
  });

  group('ThemeController', () {
    test('começa claro por padrão', () {
      // Arrange
      final controller = ThemeController(repository);

      // Act
      final dark = controller.isDark;

      // Assert
      expect(dark, isFalse);
    });

    test('começa no tema recebido', () {
      // Arrange
      final controller = ThemeController(repository, dark: true);

      // Act
      final dark = controller.isDark;

      // Assert
      expect(dark, isTrue);
    });

    test('alternar troca o tema e salva a escolha', () async {
      // Arrange
      final controller = ThemeController(repository);

      // Act
      await controller.toggle();

      // Assert
      expect(controller.isDark, isTrue);
      expect(await repository.isDark(), isTrue);
    });

    test('recarregar lê o tema salvo e avisa a tela', () async {
      // Arrange
      final controller = ThemeController(repository);
      await repository.setDark(true);
      var notified = 0;
      controller.addListener(() => notified++);

      // Act
      await controller.reload();

      // Assert
      expect(controller.isDark, isTrue);
      expect(notified, 1);
    });
  });
}
