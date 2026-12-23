import 'package:clt/core/widgets/link_text.dart';
import 'package:clt/core/widgets/page_header.dart';
import 'package:clt/core/widgets/pill_segmented.dart';
import 'package:clt/core/widgets/section_label.dart';
import 'package:clt/core/widgets/status_pill.dart';
import 'package:clt/core/widgets/thin_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';

void main() {
  group('PillSegmented', () {
    testWidgets('tocar numa opção avisa qual foi escolhida', (tester) async {
      // Arrange
      final chosen = <bool>[];
      await tester.pumpApp(
        Scaffold(
          body: PillSegmented<bool>(
            options: const [(false, 'Claro'), (true, 'Escuro')],
            selected: false,
            onChanged: chosen.add,
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Escuro'));
      await tester.pumpAndSettle();

      // Assert
      expect(chosen, [true]);
    });
  });

  group('SectionLabel', () {
    testWidgets('mostra o título em caixa alta e lê o original', (tester) async {
      // Arrange
      const title = 'Seus dados';

      // Act
      await tester.pumpApp(const Scaffold(body: SectionLabel(title)));

      // Assert
      expect(find.text('SEUS DADOS'), findsOneWidget);
      expect(find.bySemanticsLabel(title), findsOneWidget);
    });
  });

  group('LinkText', () {
    testWidgets('tocar no link chama a ação', (tester) async {
      // Arrange
      var taps = 0;
      await tester.pumpApp(Scaffold(body: LinkText('Ver todos', onTap: () => taps++)));

      // Act
      await tester.tap(find.text('Ver todos'));

      // Assert
      expect(taps, 1);
    });
  });

  group('StatusPill', () {
    testWidgets('mostra o texto e o ícone', (tester) async {
      // Arrange
      const pill = StatusPill(
        text: 'Meta batida',
        background: Colors.green,
        foreground: Colors.white,
        icon: Icons.check_rounded,
      );

      // Act
      await tester.pumpApp(const Scaffold(body: Center(child: pill)));

      // Assert
      expect(find.text('Meta batida'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });
  });

  group('ThinProgress', () {
    testWidgets('anuncia o progresso limitado entre 0 e 100%', (tester) async {
      // Arrange
      const progress = ThinProgress(
        value: 1.7,
        color: Colors.green,
        track: Colors.grey,
        semanticsLabel: 'Meta',
      );

      // Act
      await tester.pumpApp(const Scaffold(body: progress));

      // Assert
      expect(tester.getSemantics(find.byType(ThinProgress)).value, '100%');
    });
  });

  group('PageHeader', () {
    testWidgets('o botão voltar fecha a tela', (tester) async {
      // Arrange
      await tester.pumpPushed(const Scaffold(body: PageHeader(title: 'Reserva')));

      // Act
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Reserva'), findsNothing);
      expect(find.text('abrir'), findsOneWidget);
    });
  });
}
