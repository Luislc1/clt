import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Mesmo `builder` do `CltApp`: tocar fora do campo tira o foco (fecha o teclado).
Widget _app(Widget home) => MaterialApp(
  builder: (context, child) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
    child: child!,
  ),
  home: home,
);

void main() {
  testWidgets('tocar fora fecha o teclado; tocar num botão ainda funciona', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      _app(
        Scaffold(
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

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tapAt(const Offset(200, 200));
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.context?.widget, isNot(isA<EditableText>()));
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.text('Botão'));
    expect(pressed, 1);
  });
}
