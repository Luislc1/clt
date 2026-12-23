import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/services/recurrence_engine.dart';

class FakeRecurrenceRepository implements RecurrenceRepository {
  FakeRecurrenceRepository([Iterable<Recurrence> recurrences = const []]) {
    for (final recurrence in recurrences) {
      _nextId = recurrence.id != null && recurrence.id! >= _nextId ? recurrence.id! + 1 : _nextId;
      this.recurrences.add(recurrence);
    }
  }

  final recurrences = <Recurrence>[];
  final launched = <String, Set<int>>{};
  final materializedOn = <DateTime>[];
  var _nextId = 1;

  static const _engine = RecurrenceEngine();

  void markLaunched(int id, DateTime month) =>
      launched.putIfAbsent(Dates.refMonth(month), () => {}).add(id);

  Recurrence byId(int id) => recurrences.firstWhere((r) => r.id == id);

  @override
  Future<List<Recurrence>> active() async => [
    for (final recurrence in recurrences)
      if (recurrence.active && recurrence.endDate == null) recurrence,
  ];

  @override
  Future<Set<int>> launchedIn(String refMonth) async => {...?launched[refMonth]};

  @override
  Future<int> insert(Recurrence recurrence) async {
    final id = _nextId++;
    recurrences.add(recurrence.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateAmountAndDay(
    Recurrence recurrence, {
    required int amountCents,
    required int billingDay,
  }) async =>
      _replace(recurrence.id!, (r) => r.copyWith(amountCents: amountCents, billingDay: billingDay));

  @override
  Future<void> cancel(int id, DateTime today) async =>
      _replace(id, (r) => r.copyWith(endDate: Dates.lastDayOfMonth(today)));

  @override
  Future<int> materializeDue(DateTime today) async {
    materializedOn.add(today);
    return 0;
  }

  @override
  Future<bool> launchThisMonth(Recurrence recurrence, DateTime today) async {
    final month = Dates.refMonth(today);
    final due = _engine.dueOccurrences(recurrence, today).any((o) => o.refMonth == month);
    if (!due) return false;
    return launched.putIfAbsent(month, () => {}).add(recurrence.id!);
  }

  void _replace(int id, Recurrence Function(Recurrence) change) {
    final index = recurrences.indexWhere((r) => r.id == id);
    recurrences[index] = change(recurrences[index]);
  }
}
