import 'package:clt/controllers/recurrences_controller.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/models/recurrence.dart';
import 'package:clt/services/recurrence_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Recurrence _fixed(int id, String name, int day) => Recurrence(
  id: id,
  kind: RecurrenceKind.fixedBill,
  description: name,
  amountCents: 60000,
  categoryId: 1,
  channel: Channel.inPerson,
  billingDay: day,
  startDate: DateTime(2026, 1, 1),
);

/// Aluguel e Internet já cobraram neste mês (dia 1); só a Internet tem lançamento.
class _Repo extends Fake implements RecurrenceRepository {
  final launched = <int>{2};
  final list = [_fixed(1, 'Aluguel', 1), _fixed(2, 'Internet', 1), _fixed(3, 'Luz', 28)];

  @override
  RecurrenceEngine get engine => const RecurrenceEngine();
  @override
  Future<List<Recurrence>> active() async => list;
  @override
  Future<Set<int>> launchedIn(String refMonth) async => launched;
  @override
  Future<bool> launchThisMonth(Recurrence r, DateTime today) async => launched.add(r.id!);
}

void main() {
  test('"Lançado" só quando o lançamento do mês existe; excluído vira "Não lançado"', () async {
    final repo = _Repo();
    final c = RecurrencesController(repo);
    await c.load();
    RecurrenceItem item(String name) => c.items.firstWhere((i) => i.recurrence.description == name);

    expect(item('Aluguel').dueThisMonth, isTrue);
    expect(item('Aluguel').missingThisMonth, isTrue); // o dia passou, mas foi excluído
    expect(item('Internet').missingThisMonth, isFalse);
    if (Dates.today().day < 28) {
      expect(item('Luz').dueThisMonth, isFalse); // ainda vai cobrar: "dia 28"
      expect(item('Luz').missingThisMonth, isFalse);
    }

    // "Lançar em dezembro"
    expect(await c.launchThisMonth(item('Aluguel').recurrence), isTrue);
    expect(item('Aluguel').missingThisMonth, isFalse);
    expect(item('Aluguel').launched, isTrue);
  });
}
