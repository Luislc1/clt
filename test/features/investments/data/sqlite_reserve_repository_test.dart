import 'package:clt/features/investments/data/sqlite_reserve_repository.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_database.dart';

void main() {
  late SqliteReserveRepository repository;

  setUp(() async => repository = SqliteReserveRepository(await openTestDatabase()));

  group('SqliteReserveRepository', () {
    test('o total soma guardados e desconta retiradas', () async {
      // Arrange
      await repository.deposit(50000, DateTime(2026, 12, 1));

      // Act
      await repository.withdraw(20000, DateTime(2026, 12, 5));

      // Assert
      expect(await repository.total(), 30000);
    });

    test('ajustar o total grava só a diferença', () async {
      // Arrange
      await repository.deposit(50000, DateTime(2026, 12, 1));

      // Act
      await repository.setTotal(80000, DateTime(2026, 12, 5), byVoice: true);

      // Assert
      final adjust = (await repository.history()).first;
      expect(await repository.total(), 80000);
      expect(adjust.kind, ReserveMove.adjust);
      expect(adjust.amountCents, 30000);
      expect(adjust.byVoice, isTrue);
    });

    test('ajuste não conta como dinheiro movido no mês', () async {
      // Arrange
      await repository.deposit(50000, DateTime(2026, 12, 1));
      await repository.setTotal(80000, DateTime(2026, 12, 5));
      await repository.deposit(10000, DateTime(2026, 11, 30));

      // Act
      final moved = await repository.movedInMonth(DateTime(2026, 12));

      // Assert
      expect(moved, 50000);
    });

    test('o histórico vem do mais novo para o mais antigo', () async {
      // Arrange
      await repository.deposit(100, DateTime(2026, 12, 1), note: 'primeiro');
      await repository.deposit(200, DateTime(2026, 12, 9), note: 'segundo');

      // Act
      final history = await repository.history();

      // Assert
      expect(history.map((m) => m.note), ['segundo', 'primeiro']);
    });

    test('excluir um movimento desfaz o valor', () async {
      // Arrange
      await repository.deposit(50000, DateTime(2026, 12, 1));
      final id = (await repository.history()).single.id!;

      // Act
      await repository.delete(id);

      // Assert
      expect(await repository.total(), 0);
    });
  });
}
