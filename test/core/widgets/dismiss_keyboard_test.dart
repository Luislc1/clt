import 'package:clt/core/widgets/dismiss_keyboard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late int pressed;

  Future<void> pumpForm(WidgetTester tester) async {
    pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => DismissKeyboard(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              const TextField(),
              const SizedBox(height: 300),
              TextButton(onPressed: () => pressed++, child: const Text('Botão')),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('tocar fora do campo fecha o teclado', (tester) async {
    // Arrange
    await pumpForm(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();

    // Act
    await tester.tapAt(const Offset(200, 200));
    await tester.pump();

    // Assert
    expect(tester.testTextInput.isVisible, isFalse);
    expect(FocusManager.instance.primaryFocus?.context?.widget, isNot(isA<EditableText>()));
  });

  testWidgets('botões continuam recebendo o toque', (tester) async {
    // Arrange
    await pumpForm(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();

    // Act
    await tester.tap(find.text('Botão'));

    // Assert
    expect(pressed, 1);
  });
}
