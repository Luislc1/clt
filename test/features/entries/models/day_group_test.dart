import 'package:clt/features/entries/models/day_group.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  final entries = [
    TestData.entry(description: 'a', amountCents: 1000, date: DateTime(2026, 12, 3, 9)),
    TestData.entry(description: 'b', amountCents: 500, date: DateTime(2026, 12, 5)),
    TestData.entry(
      type: EntryType.income,
      description: 'c',
      amountCents: 3000,
      date: DateTime(2026, 12, 3, 18),
    ),
  ];

  group('DayGroup.group', () {
    test('junta os lançamentos do mesmo dia na ordem em que chegam', () {
      // Arrange
      final input = entries;

      // Act
      final groups = DayGroup.group(input);

      // Assert
      expect(groups.map((g) => g.date), [DateTime(2026, 12, 3), DateTime(2026, 12, 5)]);
      expect(groups.first.entries.map((e) => e.description), ['a', 'c']);
    });

    test('pode ordenar do dia mais novo para o mais antigo', () {
      // Arrange
      final input = entries;

      // Act
      final groups = DayGroup.group(input, newestFirst: true);

      // Assert
      expect(groups.map((g) => g.date.day), [5, 3]);
    });

    test('o saldo do dia soma receitas e desconta gastos', () {
      // Arrange
      final groups = DayGroup.group(entries);

      // Act
      final balance = groups.first.balanceCents;

      // Assert
      expect(balance, 3000 - 1000);
    });
  });
}
