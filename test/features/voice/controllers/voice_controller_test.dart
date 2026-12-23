import 'dart:async';

import 'package:clt/features/assistant/data/key_value_ai_settings_repository.dart';
import 'package:clt/features/assistant/data/key_value_prompt_repository.dart';
import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/assistant/data/stored_ai_config_reader.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';
import 'package:clt/features/voice/services/speech_recognizer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_category_repository.dart';
import '../../../support/fakes/fake_connectivity_checker.dart';
import '../../../support/fakes/fake_expense_interpreter.dart';
import '../../../support/fakes/fake_recurrence_repository.dart';
import '../../../support/fakes/fake_speech_recognizer.dart';
import '../../../support/fakes/in_memory_key_value_store.dart';
import '../../../support/fakes/in_memory_secret_store.dart';
import '../../../support/test_data.dart';

void main() {
  late SecureApiKeyRepository keys;
  late FakeSpeechRecognizer speech;
  late FakeExpenseInterpreter interpreter;
  late FakeConnectivityChecker connectivity;
  late FakeRecurrenceRepository recurrences;
  late VoiceController voice;

  setUp(() async {
    final store = InMemoryKeyValueStore();
    keys = SecureApiKeyRepository(InMemorySecretStore());
    await keys.save(AiProvider.gemini, 'AIza-1234');
    speech = FakeSpeechRecognizer();
    interpreter = FakeExpenseInterpreter();
    connectivity = FakeConnectivityChecker();
    recurrences = FakeRecurrenceRepository();
    voice = VoiceController(
      speech: speech,
      interpreter: interpreter,
      config: StoredAiConfigReader(
        KeyValueAiSettingsRepository(store),
        keys,
        KeyValuePromptRepository(store),
      ),
      categories: const FakeCategoryRepository(),
      connectivity: connectivity,
      recurrences: recurrences,
    );
  });

  group('VoiceController.precheck', () {
    test('sem chave da IA pede a configuração', () async {
      // Arrange
      await keys.clear();

      // Act
      final result = await voice.precheck();

      // Assert
      expect(result, VoicePrecheck.noKey);
    });

    test('sem internet avisa que está offline', () async {
      // Arrange
      connectivity.online = false;

      // Act
      final result = await voice.precheck();

      // Assert
      expect(result, VoicePrecheck.offline);
    });

    test('com chave e internet libera a gravação', () async {
      // Arrange
      connectivity.online = true;

      // Act
      final result = await voice.precheck();

      // Assert
      expect(result, VoicePrecheck.ok);
    });
  });

  group('VoiceController.start', () {
    test('começa a ouvir e mostra o que foi dito', () async {
      // Arrange
      await voice.start();

      // Act
      speech.hear('Gastei 45 no posto');

      // Assert
      expect(voice.state, VoiceState.listening);
      expect(voice.transcript, 'Gastei 45 no posto');
    });

    test('sem chave da IA mostra o erro e pede a chave', () async {
      // Arrange
      await keys.clear();

      // Act
      await voice.start();

      // Assert
      expect(voice.state, VoiceState.error);
      expect(voice.needsApiKey, isTrue);
    });

    test('sem permissão do microfone pede para liberar nos ajustes', () async {
      // Arrange
      speech.availability = SpeechAvailability.permissionDenied;

      // Act
      await voice.start();

      // Assert
      expect(voice.state, VoiceState.error);
      expect(voice.needsPermission, isTrue);
      expect(voice.errorMessage, contains('microfone'));
    });
  });

  group('VoiceController.stopAndParse', () {
    test('interpreta a fala e deixa o rascunho pronto', () async {
      // Arrange
      await voice.start();
      speech.hear('Gastei 45 no posto');

      // Act
      await voice.stopAndParse();

      // Assert
      expect(voice.state, VoiceState.ready);
      expect(voice.draft?.amountCents, 4500);
      expect(interpreter.requests.single.transcript, 'Gastei 45 no posto');
    });

    test('envia as categorias e os custos fixos ativos para a IA', () async {
      // Arrange
      recurrences.recurrences.add(TestData.recurrence(description: 'Netflix'));
      await voice.start();
      speech.hear('cancelei a Netflix');

      // Act
      await voice.stopAndParse();

      // Assert
      final request = interpreter.requests.single;
      expect(request.categories, TestData.categories);
      expect(request.fixedCosts, ['Netflix (assinatura)']);
    });

    test('sem fala nenhuma avisa que não ouviu', () async {
      // Arrange
      await voice.start();

      // Act
      await voice.stopAndParse();

      // Assert
      expect(voice.state, VoiceState.error);
      expect(voice.errorMessage, contains('Não ouvi nada'));
    });

    test('chave recusada pela IA mostra a mensagem e pede outra chave', () async {
      // Arrange
      interpreter.error = const AiException(
        'Chave da API inválida',
        isAuthError: true,
        detail: 'HTTP 401',
      );
      await voice.start();
      speech.hear('Gastei 45');

      // Act
      await voice.stopAndParse();

      // Assert
      expect(voice.errorMessage, 'Chave da API inválida');
      expect(voice.errorDetail, 'HTTP 401');
      expect(voice.needsApiKey, isTrue);
    });

    test('erro inesperado vira mensagem amigável com o tipo do erro', () async {
      // Arrange
      interpreter.error = StateError('falhou');
      await voice.start();
      speech.hear('Gastei 45');

      // Act
      await voice.stopAndParse();

      // Assert
      expect(voice.errorMessage, contains('Algo deu errado'));
      expect(voice.errorDetail, 'StateError');
    });
  });

  group('VoiceController erros do reconhecimento', () {
    test('silêncio depois de ouvir algo interpreta o que foi dito', () async {
      // Arrange
      await voice.start();
      speech.hear('Gastei 45');

      // Act
      speech.fail(SpeechErrorKind.noMatch);
      await pumpEventQueue();

      // Assert
      expect(voice.state, VoiceState.ready);
    });

    test('microfone ocupado mostra o motivo', () async {
      // Arrange
      await voice.start();

      // Act
      speech.fail(SpeechErrorKind.busy);

      // Assert
      expect(voice.state, VoiceState.error);
      expect(voice.errorMessage, contains('ocupado'));
    });
  });

  group('VoiceController segurar para falar', () {
    test('arrastar para o lado arma o cancelamento', () async {
      // Arrange
      await voice.start(hold: true);

      // Act
      voice.setHoldDrag(-VoiceController.cancelDistance - 1);

      // Assert
      expect(voice.cancelArmed, isTrue);
    });

    test('soltar com o cancelamento armado descarta a gravação', () async {
      // Arrange
      await voice.start(hold: true);
      speech.hear('Gastei 45');
      voice.setHoldDrag(-VoiceController.cancelDistance - 1);

      // Act
      await voice.releaseHold();

      // Assert
      expect(voice.cancelled, isTrue);
      expect(voice.state, VoiceState.idle);
      expect(voice.transcript, isEmpty);
      expect(speech.cancelled, 1);
      expect(interpreter.requests, isEmpty);
    });
  });

  group('VoiceController.cancel', () {
    test('resposta da IA que chega depois de cancelar é ignorada', () async {
      // Arrange
      interpreter.pending = Completer<void>();
      await voice.start();
      speech.hear('Gastei 45 no posto');
      final parsing = voice.stopAndParse();
      while (voice.state != VoiceState.processing || interpreter.requests.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      // Act
      await voice.cancel();
      interpreter.pending!.complete();
      await parsing;

      // Assert
      expect(interpreter.requests, hasLength(1));
      expect(voice.draft, isNull);
      expect(voice.state, VoiceState.idle);
    });
  });

  group('VoiceController.reset', () {
    test('limpa a fala, o rascunho e o erro', () async {
      // Arrange
      await voice.start();
      speech.hear('Gastei 45');
      await voice.stopAndParse();

      // Act
      voice.reset();

      // Assert
      expect(voice.state, VoiceState.idle);
      expect(voice.transcript, isEmpty);
      expect(voice.draft, isNull);
      expect(voice.errorMessage, isNull);
    });
  });
}
