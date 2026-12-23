import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/investments/models/reserve_movement.dart';

class FakeReserveRepository implements ReserveRepository {
  final movements = <ReserveMovement>[];
  var _nextId = 1;

  @override
  Future<int> total() async => movements.fold<int>(0, (sum, m) => sum + m.amountCents);

  @override
  Future<List<ReserveMovement>> history() async => [...movements]
    ..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id!.compareTo(a.id!);
    });

  @override
  Future<int> movedInMonth(DateTime month) async => movements
      .where((m) => m.kind != ReserveMove.adjust && Dates.refMonth(m.date) == Dates.refMonth(month))
      .fold<int>(0, (sum, m) => sum + m.amountCents);

  @override
  Future<void> deposit(int cents, DateTime date, {String? note, bool byVoice = false}) async =>
      _add(ReserveMove.deposit, cents.abs(), date, note, byVoice);

  @override
  Future<void> withdraw(int cents, DateTime date, {String? note, bool byVoice = false}) async =>
      _add(ReserveMove.withdraw, -cents.abs(), date, note, byVoice);

  @override
  Future<void> setTotal(int cents, DateTime date, {bool byVoice = false}) async =>
      _add(ReserveMove.adjust, cents - await total(), date, null, byVoice);

  @override
  Future<void> delete(int id) async => movements.removeWhere((m) => m.id == id);

  void _add(ReserveMove kind, int cents, DateTime date, String? note, bool byVoice) {
    if (cents == 0) return;
    movements.add(
      ReserveMovement(
        id: _nextId++,
        kind: kind,
        amountCents: cents,
        date: date,
        note: note,
        byVoice: byVoice,
      ),
    );
  }
}
