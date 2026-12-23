import 'package:clt/features/investments/models/reserve_movement.dart';

abstract interface class ReserveReader {
  Future<int> total();

  Future<List<ReserveMovement>> history();

  Future<int> movedInMonth(DateTime month);
}

abstract interface class ReserveRepository implements ReserveReader {
  Future<void> deposit(int cents, DateTime date, {String? note, bool byVoice = false});

  Future<void> withdraw(int cents, DateTime date, {String? note, bool byVoice = false});

  Future<void> setTotal(int cents, DateTime date, {bool byVoice = false});

  Future<void> delete(int id);
}
