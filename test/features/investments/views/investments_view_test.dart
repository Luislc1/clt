import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/investments/views/investments_view.dart';
import 'package:clt/features/investments/views/widgets/movement_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_data.dart';
import '../../../support/test_dependencies.dart';

void main() {
  final today = Dates.today();

  late TestDependencies deps;

  Future<void> pumpReserve(WidgetTester tester) => tester.pumpApp(
    const InvestmentsView(),
    providers: deps.providers(),
    size: const Size(400, 1600),
  );

  setUp(() => deps = TestDependencies());

  group('InvestmentsView', () {
    testWidgets('reserva vazia convida a guardar', (tester) async {
      // Arrange
      deps.reserve.movements.clear();

      // Act
      await pumpReserve(tester);

      // Assert
      expect(find.text('Nada guardado ainda.'), findsOneWidget);
      expect(
        find.text('Cadastre seus custos fixos para ver quantos meses ela cobre.'),
        findsOneWidget,
      );
    });

    testWidgets('mostra quantos meses de custos fixos a reserva cobre', (tester) async {
      // Arrange
      deps.recurrences.recurrences.add(TestData.recurrence(amountCents: 100000));
      await deps.reserve.deposit(300000, today);

      // Act
      await pumpReserve(tester);

      // Assert
      expect(find.text('Cobre 3 meses dos seus custos fixos'), findsOneWidget);
      expect(find.byType(MovementTile), findsOneWidget);
    });

    testWidgets('"Guardar" abre o card da reserva', (tester) async {
      // Arrange
      await pumpReserve(tester);

      // Act
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Reserva de emergência'), findsWidgets);
      expect(find.text('Sai do saldo do mês e entra na reserva.'), findsOneWidget);
    });

    testWidgets('"Retirar" fica desativado sem dinheiro guardado', (tester) async {
      // Arrange
      deps.reserve.movements.clear();

      // Act
      await pumpReserve(tester);

      // Assert
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(of: find.text('Retirar'), matching: find.bySubtype<ButtonStyleButton>()),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('tocar num movimento e confirmar desfaz o valor', (tester) async {
      // Arrange
      await deps.reserve.deposit(50000, today);
      await pumpReserve(tester);

      // Act
      await tester.tap(find.byType(MovementTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Excluir “${ReserveMove.deposit.label}”?'), findsNothing);
      expect(await deps.reserve.total(), 0);
      expect(find.byType(MovementTile), findsNothing);
    });
  });
}
