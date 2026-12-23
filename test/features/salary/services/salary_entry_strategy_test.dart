import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/salary/services/salary_entry_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_salary_repository.dart';
import '../../../support/submissions.dart';
import '../../../support/test_data.dart';

void main() {
  final salaryDraft = EntryDraft(
    type: EntryType.income,
    amountCents: 450000,
    date: DateTime(2026, 11, 30),
  );

  group('SalaryEntryStrategy', () {
    test('aceita receita nova na categoria Salário', () {
      // Arrange
      final strategy = SalaryEntryStrategy(FakeSalaryRepository());

      // Act
      final accepts = strategy.canSave(submissionOf(salaryDraft, category: TestData.salary));

      // Assert
      expect(accepts, isTrue);
    });

    test('recusa receita em outra categoria', () {
      // Arrange
      final strategy = SalaryEntryStrategy(FakeSalaryRepository());

      // Act
      final accepts = strategy.canSave(submissionOf(salaryDraft, category: TestData.otherIncome));

      // Assert
      expect(accepts, isFalse);
    });

    test('grava o salário no mês da data', () async {
      // Arrange
      final salaries = FakeSalaryRepository();
      final strategy = SalaryEntryStrategy(salaries);

      // Act
      await strategy.save(submissionOf(salaryDraft, category: TestData.salary));

      // Assert
      expect(salaries.byMonth, {'2026-11': 450000});
    });
  });
}
