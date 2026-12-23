import 'package:clt/features/home/views/widgets/category_legend_row.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('percentOfTotal', () {
    final cases = {(300, 1000): '30%', (3, 1000): '<1%', (0, 0): '0%'};

    for (final MapEntry(key: (cents, total), value: expected) in cases.entries) {
      test('$cents de $total é "$expected"', () {
        // Arrange
        final part = cents;

        // Act
        final percent = percentOfTotal(part, total);

        // Assert
        expect(percent, expected);
      });
    }
  });
}
