import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  group('Entry', () {
    test('gasto conta como valor negativo e receita como positivo', () {
      // Arrange
      final expense = TestData.entry(amountCents: 1000);
      final income = TestData.entry(type: EntryType.income, amountCents: 1000);

      // Act
      final signed = [expense.signedCents, income.signedCents];

      // Assert
      expect(signed, [-1000, 1000]);
    });

    test('parcela mostra o número no título', () {
      // Arrange
      final entry = Entry.fromMap({
        ...TestData.entry(description: 'Fone').toMap(),
        'installment_number': 2,
        'total_installments': 3,
      });

      // Act
      final title = entry.displayTitle;

      // Assert
      expect(title, 'Fone (2/3)');
    });

    test('categoria personalizada aparece no lugar do nome da categoria', () {
      // Arrange
      final entry = Entry.fromMap({
        ...TestData.entry(category: TestData.other).toMap(),
        'custom_category': 'Hobbies',
        'category_name': 'Outro',
      });

      // Act
      final label = entry.categoryLabel;

      // Assert
      expect(label, 'Hobbies');
    });

    test('sobrevive à ida e volta pelo banco', () {
      // Arrange
      final original = TestData.entry(id: 4, description: 'Feira', date: DateTime(2026, 12, 5));

      final row = original.toMap();

      // Act
      final copy = Entry.fromMap(row);

      // Assert
      expect(copy.toMap(), row);
    });
  });
}
