import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';
import 'package:clt/features/voice/views/voice_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  const spoken = 'Gastei 45 no posto hoje';

  late TestDependencies deps;
  late List<VoiceResult?> results;

  VoiceController voiceOf(WidgetTester tester) =>
      Provider.of<VoiceController>(tester.element(find.text('abrir')), listen: false);

  Future<void> pumpLauncher(WidgetTester tester) => tester.pumpApp(
    Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () async => results.add(await VoiceView.open(context)),
          child: const Text('abrir'),
        ),
      ),
    ),
    providers: deps.providers(),
  );

  Future<void> openView(WidgetTester tester) async {
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> openListening(WidgetTester tester) async {
    await deps.saveApiKey();
    await pumpLauncher(tester);
    await voiceOf(tester).start();
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> openUnderstood(WidgetTester tester) async {
    await pumpLauncher(tester);
    voiceOf(tester)
      ..state = VoiceState.ready
      ..transcript = spoken
      ..draft = EntryDraft(
        amountCents: 4500,
        description: 'Combustível',
        categorySlug: 'transporte',
        source: EntrySource.voice,
        transcript: spoken,
      );
    await openView(tester);
  }

  void expectClosedWithoutSaving() {
    expect(find.text('Entendi assim'), findsNothing);
    expect(results, [null]);
    expect(deps.entries.entries, isEmpty);
  }

  setUp(() {
    deps = TestDependencies();
    results = [];
  });

  group('VoiceView "Entendi assim"', () {
    testWidgets('mostra a frase entendida', (tester) async {
      // Arrange
      await pumpLauncher(tester);

      // Act
      await openUnderstood(tester);

      // Assert
      expect(find.text('Entendi assim'), findsOneWidget);
      expect(find.text('“$spoken”'), findsOneWidget);
    });

    testWidgets('o X fecha sem lançar', (tester) async {
      // Arrange
      await openUnderstood(tester);

      // Act
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      // Assert
      expectClosedWithoutSaving();
    });

    testWidgets('arrastar o topo do card para baixo fecha', (tester) async {
      // Arrange
      await openUnderstood(tester);

      // Act
      await tester.drag(find.text('Entendi assim'), const Offset(0, 300));
      await tester.pumpAndSettle();

      // Assert
      expectClosedWithoutSaving();
    });

    testWidgets('soltar rápido para baixo fecha mesmo arrastando pouco', (tester) async {
      // Arrange
      await openUnderstood(tester);

      // Act
      await tester.fling(find.text('Entendi assim'), const Offset(0, 60), 1500);
      await tester.pumpAndSettle();

      // Assert
      expectClosedWithoutSaving();
    });

    testWidgets('arrastar pouco devolve o card ao lugar', (tester) async {
      // Arrange
      await openUnderstood(tester);
      final top = tester.getTopLeft(find.text('Entendi assim')).dy;

      // Act
      await tester.drag(find.text('Entendi assim'), const Offset(0, 50));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Entendi assim'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Entendi assim')).dy, top);
      expect(results, isEmpty);
    });

    testWidgets('confirmar lança e fecha avisando que salvou', (tester) async {
      // Arrange
      await openUnderstood(tester);

      // Act
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [VoiceResult.saved]);
      expect(deps.entries.entries.single.amountCents, 4500);
    });
  });

  group('VoiceView ouvindo', () {
    testWidgets('mostra a fala enquanto ouve', (tester) async {
      // Arrange
      await openListening(tester);

      // Act
      deps.speech.hear(spoken);
      await tester.pump();

      // Assert
      expect(find.text('Toque para enviar'), findsOneWidget);
      expect(find.textContaining('Gastei'), findsWidgets);
    });

    testWidgets('"Digitar em vez de falar" cancela e pede o formulário', (tester) async {
      // Arrange
      await openListening(tester);

      // Act
      await tester.tap(find.text('Digitar em vez de falar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Assert
      expect(results, [VoiceResult.manual]);
      expect(deps.speech.cancelled, 1);
    });
  });

  group('VoiceView erro', () {
    testWidgets('sem chave da IA oferece trocar a chave', (tester) async {
      // Arrange
      await pumpLauncher(tester);
      await voiceOf(tester).start();
      await openView(tester);

      // Act
      await tester.tap(find.text('Trocar chave da API'));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [VoiceResult.apiKey]);
    });
  });
}
