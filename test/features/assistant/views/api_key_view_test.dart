import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/views/api_key_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late TestDependencies deps;

  Finder keyField(AiProvider provider) =>
      find.widgetWithText(TextField, 'Chave da API · ${provider.label}');

  Future<void> saveKey(WidgetTester tester, AiProvider provider, String key) async {
    await tester.enterText(keyField(provider), key);
    await tester.ensureVisible(find.text('Salvar e testar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar e testar'));
    await tester.pumpAndSettle();
  }

  setUp(() => deps = TestDependencies());

  group('ApiKeyView', () {
    testWidgets('mostra os passos para gerar a chave do provedor escolhido', (tester) async {
      // Arrange
      await tester.pumpPushed(const ApiKeyView(), providers: deps.providers());

      // Act
      await tester.tap(find.text(AiProvider.anthropic.label));
      await tester.pumpAndSettle();

      // Assert
      for (final (index, step) in AiProvider.anthropic.keySteps.indexed) {
        expect(find.text('${index + 1}. $step'), findsOneWidget);
      }
      expect(keyField(AiProvider.anthropic), findsOneWidget);
    });

    testWidgets('só o OpenAI pede o endereço da API', (tester) async {
      // Arrange
      await tester.pumpPushed(const ApiKeyView(), providers: deps.providers());

      // Act
      await tester.tap(find.text(AiProvider.openai.label));
      await tester.pumpAndSettle();

      // Assert
      expect(find.widgetWithText(TextField, 'Endereço da API'), findsOneWidget);
    });

    testWidgets('chave aceita é salva e a tela fecha avisando', (tester) async {
      // Arrange
      await tester.pumpPushed(const ApiKeyView(), providers: deps.providers());

      // Act
      await saveKey(tester, AiProvider.gemini, 'AIza-nova-1234');

      // Assert
      expect(find.byType(ApiKeyView), findsNothing);
      expect(find.text('Chave salva e testada. Usando Gemini.'), findsOneWidget);
      expect(await deps.apiKeys.read(AiProvider.gemini), 'AIza-nova-1234');
    });

    testWidgets('chave recusada continua na tela mostrando o motivo', (tester) async {
      // Arrange
      deps.keyTester.error = const AiException(
        'Chave da API inválida',
        isAuthError: true,
        detail: 'HTTP 401',
      );
      await tester.pumpPushed(const ApiKeyView(), providers: deps.providers());

      // Act
      await saveKey(tester, AiProvider.gemini, 'ruim');

      // Assert
      expect(find.byType(ApiKeyView), findsOneWidget);
      expect(find.text('Chave da API inválida\nHTTP 401'), findsOneWidget);
      expect(deps.secrets.values, isEmpty);
    });

    testWidgets('a chave fica escondida até pedir para mostrar', (tester) async {
      // Arrange
      await tester.pumpPushed(const ApiKeyView(), providers: deps.providers());
      await tester.enterText(keyField(AiProvider.gemini), 'AIza-segredo');

      // Act
      await tester.tap(find.byTooltip('Mostrar chave'));
      await tester.pump();

      // Assert
      final field = tester.widget<EditableText>(find.byType(EditableText).last);
      expect(field.obscureText, isFalse);
      expect(find.byTooltip('Ocultar chave'), findsOneWidget);
    });
  });

  group('ApiKeyView na primeira abertura', () {
    testWidgets('"Configurar depois" marca a configuração como feita', (tester) async {
      // Arrange
      await tester.pumpApp(const ApiKeyView(isOnboarding: true), providers: deps.providers());

      // Act
      await tester.ensureVisible(find.text('Configurar depois (lançar só manualmente)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Configurar depois (lançar só manualmente)'));
      await tester.pumpAndSettle();

      // Assert
      expect(await deps.onboarding.isDone(), isTrue);
    });
  });
}
