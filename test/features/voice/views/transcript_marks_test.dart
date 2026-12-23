import 'package:clt/features/voice/views/transcript_marks.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _marked(List<TranscriptMark> marks, MarkKind kind) => [
  for (final mark in marks)
    if (mark.kind == kind) mark.text,
];

void main() {
  group('markTranscript', () {
    test('os trechos juntos reproduzem a frase original', () {
      // Arrange
      const text = 'Abasteci 200 reais no posto Shell em três vezes';

      // Act
      final marks = markTranscript(text);

      // Assert
      expect(marks.map((mark) => mark.text).join(), text);
    });

    test('frase vazia não gera trechos', () {
      // Arrange
      const text = '';

      // Act
      final marks = markTranscript(text);

      // Assert
      expect(marks, isEmpty);
    });

    test('marca valor com unidade, parcelas e lugar', () {
      // Arrange
      const text = 'Abasteci 200 reais no posto Shell em três vezes';

      // Act
      final marks = markTranscript(text);

      // Assert
      expect(_marked(marks, MarkKind.amount), ['200 reais', 'três vezes']);
      expect(_marked(marks, MarkKind.place), ['posto Shell']);
    });

    test('mantém inteiro o nome de lugar com "da"', () {
      // Arrange
      const text = 'Almocei no Restaurante da Maria, 32 reais, no Pix';

      // Act
      final marks = markTranscript(text);

      // Assert
      expect(_marked(marks, MarkKind.place), ['Restaurante da Maria']);
      expect(_marked(marks, MarkKind.amount), ['32 reais']);
    });

    test('trata "um" como artigo e "3x" como parcela', () {
      // Arrange
      const text = 'Comprei um tênis de 600 no crédito em 3x';

      // Act
      final marks = markTranscript(text);

      // Assert
      expect(_marked(marks, MarkKind.amount), ['600', '3x']);
    });
  });

  group('hintsFor', () {
    test('frase vazia não acende nenhuma dica', () {
      // Arrange
      const text = '';

      // Act
      final hints = hintsFor(text);

      // Assert
      expect([hints.amount, hints.place, hints.when, hints.recurring], everyElement(isFalse));
    });

    test('acende quanto, onde e quando conforme a frase', () {
      // Arrange
      const text = 'Gastei 45 no posto Shell ontem';

      // Act
      final hints = hintsFor(text);

      // Assert
      expect([hints.amount, hints.place, hints.when], everyElement(isTrue));
      expect(hints.recurring, isFalse);
    });

    for (final text in ['Assinei a Netflix, 55,90 por mês', 'Comprei um fone em 5 vezes']) {
      test('acende recorrência em "$text"', () {
        // Arrange
        final sentence = text;

        // Act
        final hints = hintsFor(sentence);

        // Assert
        expect(hints.recurring, isTrue);
      });
    }
  });
}
