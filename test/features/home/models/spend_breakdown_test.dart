import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/models/spend_breakdown.dart';
import 'package:flutter_test/flutter_test.dart';

List<CategoryTotal> _totals(List<int> cents) => [
  for (final (index, value) in cents.indexed)
    CategoryTotal(
      categoryId: index + 1,
      slug: 'cat${index + 1}',
      name: 'Cat ${index + 1}',
      icon: 'label',
      totalCents: value,
    ),
];

void main() {
  group('SpendBreakdown', () {
    test('com mais fatias que o limite, agrupa o resto em "Outras"', () {
      // Arrange
      final totals = _totals([50000, 30000, 20000, 15000, 10000, 5000, 2000, 1500, 1000, 500]);

      // Act
      final breakdown = SpendBreakdown(totals);

      // Assert
      expect(breakdown.top.map((c) => c.name), ['Cat 1', 'Cat 2', 'Cat 3', 'Cat 4']);
      expect(breakdown.otherCount, 6);
      expect(breakdown.otherCents, 10000 + 5000 + 2000 + 1500 + 1000 + 500);
      expect(breakdown.totalCents, 135000);
    });

    test('até o limite de fatias, todas aparecem sem "Outras"', () {
      // Arrange
      final totals = _totals([50000, 30000, 20000, 15000, 10000]);

      // Act
      final breakdown = SpendBreakdown(totals);

      // Assert
      expect(breakdown.top, hasLength(5));
      expect(breakdown.otherCount, 0);
      expect(breakdown.otherCents, 0);
    });
  });
}
