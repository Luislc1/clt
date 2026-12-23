import 'package:clt/features/assistant/data/key_value_prompt_repository.dart';
import 'package:clt/features/assistant/services/expense_prompt.dart';
import 'package:clt/features/assistant/views/prompt_settings_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late TestDependencies deps;

  Finder fieldWith(String text) =>
      find.byWidgetPredicate((widget) => widget is TextField && widget.controller?.text == text);

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 400, scrollable: find.byType(Scrollable).first);

  Future<void> openPrompt(WidgetTester tester) =>
      tester.pumpPushed(const PromptSettingsView(), providers: deps.providers());

  setUp(() => deps = TestDependencies());

  group('PromptSettingsView', () {
    testWidgets('começa com as instruções padrão do app', (tester) async {
      // Arrange
      const instructions = ExpensePrompt.defaultSystemTemplate;

      // Act
      await openPrompt(tester);

      // Assert
      expect(fieldWith(instructions), findsOneWidget);
    });

    testWidgets('a entrada padrão é só a frase falada', (tester) async {
      // Arrange
      await openPrompt(tester);

      // Act
      await scrollTo(tester, fieldWith(ExpensePrompt.defaultInputTemplate));

      // Assert
      expect(fieldWith(ExpensePrompt.defaultInputTemplate), findsOneWidget);
    });

    testWidgets('salvar um texto novo grava o prompt personalizado e fecha', (tester) async {
      // Arrange
      await openPrompt(tester);
      await scrollTo(tester, fieldWith(ExpensePrompt.defaultInputTemplate));
      await tester.enterText(fieldWith(ExpensePrompt.defaultInputTemplate), 'Frase: {frase}');

      // Act
      await tester.tap(find.widgetWithText(TextButton, 'Salvar').first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Prompt salvo'), findsOneWidget);
      expect(deps.store.values[KeyValuePromptRepository.inputKey], 'Frase: {frase}');
    });

    testWidgets('"Restaurar padrão" volta o texto original', (tester) async {
      // Arrange
      await openPrompt(tester);
      await scrollTo(tester, fieldWith(ExpensePrompt.defaultInputTemplate));
      await tester.enterText(fieldWith(ExpensePrompt.defaultInputTemplate), 'Frase: {frase}');
      await tester.pump();
      final restore = find.byWidgetPredicate(
        (widget) => widget is TextButton && widget.onPressed != null && widget.child is Text,
      );
      final enabled = find.ancestor(of: find.text('Restaurar padrão'), matching: restore);
      await tester.ensureVisible(enabled);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(enabled);
      await tester.pump();

      // Assert
      expect(fieldWith(ExpensePrompt.defaultInputTemplate), findsOneWidget);
    });
  });
}
