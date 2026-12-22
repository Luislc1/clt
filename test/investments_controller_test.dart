import 'package:clt/controllers/investments_controller.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/data/repositories/reserve_repository.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/models/recurrence.dart';
import 'package:clt/models/reserve_movement.dart';
import 'package:flutter_test/flutter_test.dart';

class _Reserve extends Fake implements ReserveRepository {
  int current = 0;
  @override
  Future<int> total() async => current;
  @override
  Future<List<ReserveMovement>> history({int? limit}) async => const [];
}

class _Recurrences extends Fake implements RecurrenceRepository {
  int monthly = 0;
  @override
  Future<List<Recurrence>> active() async => [
    if (monthly > 0)
      Recurrence(
        kind: RecurrenceKind.fixedBill,
        description: 'Aluguel',
        amountCents: monthly,
        categoryId: 1,
        channel: Channel.inPerson,
        billingDay: 10,
        startDate: DateTime(2026, 1, 10),
      ),
  ];
}

void main() {
  test('meta = 6 meses de custos fixos; mostra quantos meses a reserva cobre', () async {
    final reserve = _Reserve()..current = 300000;
    final fixed = _Recurrences()..monthly = 150000;
    final c = InvestmentsController(reserve, fixed);
    await c.load();
    expect(c.totalCents, 300000);
    expect(c.goalCents, 900000);
    expect(c.monthsCovered, 2);
    expect(c.goalProgress, closeTo(1 / 3, 1e-9));
  });

  test('sem custos fixos não há meta; acima da meta o progresso para em 100%', () async {
    final reserve = _Reserve()..current = 500000;
    final fixed = _Recurrences();
    final c = InvestmentsController(reserve, fixed);
    await c.load();
    expect(c.goalCents, isNull);
    expect(c.monthsCovered, isNull);

    fixed.monthly = 10000;
    await c.load();
    expect(c.goalProgress, 1);
  });
}
