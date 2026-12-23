import 'package:clt/features/salary/data/sqlite_salary_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_database.dart';

void main() {
  late SqliteSalaryRepository repository;

  setUp(() async => repository = SqliteSalaryRepository(await openTestDatabase()));

  group('SqliteSalaryRepository', () {
    test('guarda um salário por mês', () async {
      // Arrange
      await repository.set(DateTime(2026, 11, 5), 400000);

      // Act
      await repository.set(DateTime(2026, 12, 30), 450000);

      // Assert
      expect(await repository.of(DateTime(2026, 11)), 400000);
      expect(await repository.of(DateTime(2026, 12, 1)), 450000);
    });

    test('definir de novo substitui o salário do mês', () async {
      // Arrange
      await repository.set(DateTime(2026, 12), 400000);

      // Act
      await repository.set(DateTime(2026, 12), 450000);

      // Assert
      expect(await repository.of(DateTime(2026, 12)), 450000);
    });

    test('limpar apaga só o mês pedido', () async {
      // Arrange
      await repository.set(DateTime(2026, 11), 400000);
      await repository.set(DateTime(2026, 12), 450000);

      // Act
      await repository.clear(DateTime(2026, 12));

      // Assert
      expect(await repository.of(DateTime(2026, 12)), isNull);
      expect(await repository.of(DateTime(2026, 11)), 400000);
    });
  });
}
