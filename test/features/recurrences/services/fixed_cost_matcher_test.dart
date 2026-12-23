import 'package:clt/features/recurrences/services/fixed_cost_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_data.dart';

void main() {
  const matcher = FixedCostMatcher();
  final options = [
    TestData.recurrence(id: 1, description: 'Conta de Água'),
    TestData.recurrence(id: 2, description: 'Academia Smart Fit'),
    TestData.recurrence(id: 3, description: 'Luz'),
  ];

  group('FixedCostMatcher', () {
    final matches = {'conta de agua': 1, 'Smart Fit': 2, 'Luz (conta fixa)': 3};

    for (final MapEntry(key: spoken, value: id) in matches.entries) {
      test('"$spoken" encontra o custo $id', () {
        // Arrange
        final name = spoken;

        // Act
        final match = matcher.match(name, options);

        // Assert
        expect(match?.id, id);
      });
    }

    for (final spoken in ['Netflix', null, '  ']) {
      test('"$spoken" não encontra nada', () {
        // Arrange
        final name = spoken;

        // Act
        final match = matcher.match(name, options);

        // Assert
        expect(match, isNull);
      });
    }
  });
}
