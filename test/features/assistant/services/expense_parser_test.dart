import 'package:clt/features/assistant/services/expense_parser.dart';
import 'package:clt/features/entries/models/channel.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/models/payment_method.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/ai_fixtures.dart';
import '../../../support/test_data.dart';

EntryDraft _parse(Map<String, Object?> extra, {String transcript = 'teste'}) =>
    ExpenseParser.toDraft(
      {...AiFixtures.answer, 'pagamento': 'nao_informado', ...extra},
      transcript: transcript,
      today: AiFixtures.today,
      categories: TestData.categories,
    );

void main() {
  group('ExpenseParser.toDraft lançamento', () {
    test('lê os campos de um gasto simples', () {
      // Arrange
      final answer = {
        'valor_total': 45,
        'produto': 'Combustível',
        'lugar': 'Posto',
        'data': '2026-12-20',
        'categoria': 'transporte',
        'pagamento': 'pix',
      };

      // Act
      final draft = _parse(answer, transcript: 'Gastei 45 no posto ontem');

      // Assert
      expect(draft.type, EntryType.expense);
      expect(draft.amountCents, 4500);
      expect(draft.description, 'Combustível');
      expect(draft.place, 'Posto');
      expect(draft.date, DateTime(2026, 12, 20));
      expect(draft.categorySlug, 'transporte');
      expect(draft.paymentMethod, PaymentMethod.pix);
      expect(draft.recurrence, RecurrenceKind.none);
      expect(draft.source, EntrySource.voice);
      expect(draft.transcript, 'Gastei 45 no posto ontem');
    });

    test('categoria desconhecida vira "outro" guardando o nome falado', () {
      // Arrange
      final answer = {'categoria': 'hobbies', 'categoria_outro': 'Hobbies'};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.categorySlug, 'outro');
      expect(draft.customCategory, 'Hobbies');
    });

    test('valor inválido, lugar vazio e data inválida ficam em branco ou hoje', () {
      // Arrange
      final answer = {'valor_total': -3, 'lugar': null, 'data': 'ontem'};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.amountCents, isNull);
      expect(draft.place, isNull);
      expect(draft.paymentMethod, isNull);
      expect(draft.date, AiFixtures.today);
    });

    test('parcelado mantém o valor total e limita a 48 parcelas', () {
      // Arrange
      final answer = {
        'valor_total': 450,
        'canal': 'online',
        'recorrencia': 'parcelado',
        'parcelas': 99,
        'dia_cobranca': null,
      };

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.recurrence, RecurrenceKind.installment);
      expect(draft.amountCents, 45000);
      expect(draft.installments, 48);
      expect(draft.billingDay, 21);
      expect(draft.channel, Channel.online);
    });

    test('receita nunca vira recorrência', () {
      // Arrange
      final answer = {'tipo': 'receita', 'categoria': 'salario', 'recorrencia': 'assinatura'};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.type, EntryType.income);
      expect(draft.recurrence, RecurrenceKind.none);
      expect(draft.billingDay, isNull);
    });
  });

  group('ExpenseParser.toDraft pagamento', () {
    test('sem falar de crédito fica à vista e sem parcelas', () {
      // Arrange
      final answer = <String, Object?>{'parcelas': null};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.paymentMethod, isNull);
      expect(draft.recurrence, RecurrenceKind.none);
      expect(draft.installments, isNull);
    });

    test('"no crédito em 3x" vira parcelado mesmo sem a recorrência marcada', () {
      // Arrange
      final answer = {'pagamento': 'credito', 'parcelas': 3};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.paymentMethod, PaymentMethod.credit);
      expect(draft.recurrence, RecurrenceKind.installment);
      expect(draft.installments, 3);
      expect(draft.billingDay, 21);
    });

    test('crédito sem dizer as vezes fica crédito à vista', () {
      // Arrange
      final answer = {'pagamento': 'credito', 'parcelas': 1};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.paymentMethod, PaymentMethod.credit);
      expect(draft.recurrence, RecurrenceKind.none);
    });

    test('parcelado é sempre no crédito', () {
      // Arrange
      final answer = {'recorrencia': 'parcelado', 'parcelas': 5};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.paymentMethod, PaymentMethod.credit);
      expect(draft.installments, 5);
    });
  });

  group('ExpenseParser.toDraft cancelar custo fixo', () {
    test('"cancelei a Netflix" vira ação de cancelar com o nome limpo', () {
      // Arrange
      final answer = {'acao': 'cancelar_fixo', 'fixo_nome': ' Netflix ', 'valor_total': null};

      // Act
      final draft = _parse(answer, transcript: 'cancelei a Netflix');

      // Assert
      expect(draft.action, DraftAction.cancelFixed);
      expect(draft.fixedName, 'Netflix');
      expect(draft.transcript, 'cancelei a Netflix');
    });

    test('sem ação é um lançamento comum', () {
      // Arrange
      final answer = {'acao': null};

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.action, DraftAction.entry);
    });
  });

  group('ExpenseParser.toDraft reserva de emergência', () {
    test('"coloquei 500 na reserva" vira guardar 500 na data falada', () {
      // Arrange
      final answer = {
        'acao': 'reserva',
        'reserva_movimento': 'guardar',
        'valor_total': 500,
        'data': '2026-12-20',
      };

      // Act
      final draft = _parse(answer);

      // Assert
      expect(draft.action, DraftAction.reserve);
      expect(draft.reserveMove, ReserveMove.deposit);
      expect(draft.amountCents, 50000);
      expect(draft.date, DateTime(2026, 12, 20));
    });

    final moves = {'retirar': ReserveMove.withdraw, 'definir': ReserveMove.adjust};

    for (final MapEntry(key: word, value: move) in moves.entries) {
      test('"$word" vira ${move.name}', () {
        // Arrange
        final answer = {'acao': 'reserva', 'reserva_movimento': word, 'valor_total': 200};

        // Act
        final draft = _parse(answer);

        // Assert
        expect(draft.reserveMove, move);
      });
    }

    for (final value in <Object?>['muito', -5]) {
      test('valor "$value" fica em branco', () {
        // Arrange
        final answer = {'acao': 'reserva', 'reserva_movimento': 'guardar', 'valor_total': value};

        // Act
        final draft = _parse(answer);

        // Assert
        expect(draft.amountCents, isNull);
      });
    }
  });

  group('ExpenseParser.extractJsonObject', () {
    test('extrai o objeto de dentro de cercas de markdown', () {
      // Arrange
      const text = '```json\n{"a": 1}\n```';

      // Act
      final json = ExpenseParser.extractJsonObject(text);

      // Assert
      expect(json, {'a': 1});
    });

    for (final text in ['sem json', '{quebrado']) {
      test('devolve nulo para "$text"', () {
        // Arrange
        final input = text;

        // Act
        final json = ExpenseParser.extractJsonObject(input);

        // Assert
        expect(json, isNull);
      });
    }
  });
}
