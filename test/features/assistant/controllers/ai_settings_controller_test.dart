import 'package:clt/features/assistant/controllers/ai_settings_controller.dart';
import 'package:clt/features/assistant/data/key_value_ai_settings_repository.dart';
import 'package:clt/features/assistant/data/key_value_onboarding_repository.dart';
import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_key_tester.dart';
import '../../../support/fakes/in_memory_key_value_store.dart';
import '../../../support/fakes/in_memory_secret_store.dart';

void main() {
  late InMemorySecretStore secrets;
  late SecureApiKeyRepository keys;
  late KeyValueOnboardingRepository onboarding;

  AiSettingsController controllerWith(FakeKeyTester tester) {
    final store = InMemoryKeyValueStore();
    onboarding = KeyValueOnboardingRepository(store);
    return AiSettingsController(KeyValueAiSettingsRepository(store), keys, onboarding, tester);
  }

  setUp(() {
    secrets = InMemorySecretStore();
    keys = SecureApiKeyRepository(secrets);
  });

  group('AiSettingsController.load', () {
    test('mostra só os últimos quatro caracteres da chave salva', () async {
      // Arrange
      await keys.save(AiProvider.gemini, 'AIza-gemini-1111');
      final controller = controllerWith(FakeKeyTester());

      // Act
      await controller.load();

      // Assert
      expect(controller.provider, AiProvider.gemini);
      expect(controller.hasKey, isTrue);
      expect(controller.keySuffix, '1111');
    });
  });

  group('AiSettingsController.saveKey', () {
    test('testa a chave com o modelo do provedor antes de salvar', () async {
      // Arrange
      final tester = FakeKeyTester();
      final controller = controllerWith(tester);
      await controller.load();

      // Act
      await controller.saveKey(' sk-ant-2222 ', forProvider: AiProvider.anthropic);

      // Assert
      final tested = tester.tested.single;
      expect(tested.provider, AiProvider.anthropic);
      expect(tested.apiKey, 'sk-ant-2222');
      expect(tested.model, 'claude-opus-5-5');
      expect(tested.baseUrl, isNull);
    });

    test('chave aceita passa a ser o provedor em uso e mantém as outras', () async {
      // Arrange
      await keys.save(AiProvider.gemini, 'AIza-gemini-1111');
      final controller = controllerWith(FakeKeyTester());
      await controller.load();

      // Act
      final saved = await controller.saveKey('sk-ant-2222', forProvider: AiProvider.anthropic);

      // Assert
      expect(saved, isTrue);
      expect(controller.provider, AiProvider.anthropic);
      expect(controller.keySuffix, '2222');
      expect(controller.hasKeyFor(AiProvider.gemini), isTrue);
      expect(await keys.read(AiProvider.anthropic), 'sk-ant-2222');
      expect(await onboarding.isDone(), isTrue);
    });

    test('chave recusada no teste não é salva e mostra o motivo', () async {
      // Arrange
      final tester = FakeKeyTester(
        error: const AiException('Chave da API inválida', isAuthError: true),
      );
      final controller = controllerWith(tester);
      await controller.load();

      // Act
      final saved = await controller.saveKey('ruim', forProvider: AiProvider.openai);

      // Assert
      expect(saved, isFalse);
      expect(secrets.values, isEmpty);
      expect(controller.errorMessage, contains('inválida'));
      expect(controller.provider, AiProvider.gemini);
    });

    test('chave vazia nem chega a ser testada', () async {
      // Arrange
      final tester = FakeKeyTester();
      final controller = controllerWith(tester);
      await controller.load();

      // Act
      final saved = await controller.saveKey('   ');

      // Assert
      expect(saved, isFalse);
      expect(tester.tested, isEmpty);
      expect(controller.errorMessage, AiProvider.gemini.keyHint);
    });

    test('OpenAI compatível testa e salva o endereço junto', () async {
      // Arrange
      final tester = FakeKeyTester();
      final controller = controllerWith(tester);
      await controller.load();

      // Act
      await controller.saveKey(
        'gsk-3333',
        forProvider: AiProvider.openai,
        newBaseUrl: 'https://api.groq.com/openai/v1',
      );

      // Assert
      expect(tester.tested.single.baseUrl, 'https://api.groq.com/openai/v1');
      expect(controller.baseUrl, 'https://api.groq.com/openai/v1');
    });
  });

  group('AiSettingsController.setModel', () {
    test('cada provedor guarda o próprio modelo', () async {
      // Arrange
      final controller = controllerWith(FakeKeyTester());
      await controller.load();
      await controller.setModel('gemini-3.5-pro');
      await controller.setProvider(AiProvider.anthropic);
      await controller.setModel('claude-haiku-5-5');

      // Act
      await controller.setProvider(AiProvider.gemini);

      // Assert
      expect(controller.model, 'gemini-3.5-pro');
      expect(controller.models[AiProvider.anthropic], 'claude-haiku-5-5');
    });

    test('modelo vazio volta ao padrão', () async {
      // Arrange
      final controller = controllerWith(FakeKeyTester());
      await controller.load();
      await controller.setModel('gemini-3.5-pro');

      // Act
      await controller.setModel('  ');

      // Assert
      expect(controller.model, AiProvider.gemini.defaultModel);
    });
  });

  group('AiSettingsController onboarding', () {
    test('pular a configuração marca o onboarding como feito', () async {
      // Arrange
      final controller = controllerWith(FakeKeyTester());
      await controller.load();

      // Act
      await controller.skipOnboarding();

      // Assert
      expect(controller.onboardingDone, isTrue);
      expect(await onboarding.isDone(), isTrue);
    });
  });

  group('AiSettingsController.removeKey', () {
    test('remove a chave do provedor em uso', () async {
      // Arrange
      await keys.save(AiProvider.gemini, 'AIza-gemini-1111');
      final controller = controllerWith(FakeKeyTester());
      await controller.load();

      // Act
      await controller.removeKey();

      // Assert
      expect(controller.hasKey, isFalse);
      expect(secrets.values, isEmpty);
    });
  });
}
