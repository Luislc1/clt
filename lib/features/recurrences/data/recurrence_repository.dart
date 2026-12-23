import 'package:clt/features/recurrences/models/recurrence.dart';

abstract interface class RecurrenceReader {
  Future<List<Recurrence>> active();

  Future<Set<int>> launchedIn(String refMonth);
}

abstract interface class RecurrenceRepository implements RecurrenceReader {
  Future<int> insert(Recurrence recurrence);

  Future<void> updateAmountAndDay(
    Recurrence recurrence, {
    required int amountCents,
    required int billingDay,
  });

  Future<void> cancel(int id, DateTime today);

  Future<int> materializeDue(DateTime today);

  Future<bool> launchThisMonth(Recurrence recurrence, DateTime today);
}
