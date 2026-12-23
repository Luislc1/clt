abstract interface class SalaryRepository {
  Future<int?> of(DateTime date);

  Future<void> set(DateTime date, int amountCents);

  Future<void> clear(DateTime date);
}
