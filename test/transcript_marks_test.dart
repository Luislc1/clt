import 'package:clt/views/voice/transcript_marks.dart';
import 'package:flutter_test/flutter_test.dart';

/// Trechos marcados de um tipo, na ordem em que aparecem.
List<String> marked(String text, MarkKind kind) => [
  for (final m in markTranscript(text))
    if (m.kind == kind) m.text,
];

void main() {
  test('juntando os trechos, volta a frase original', () {
    const text = 'Abasteci 200 reais no posto Shell em três vezes';
    expect(markTranscript(text).map((m) => m.text).join(), text);
    expect(markTranscript(''), isEmpty);
  });

  test('valor com a unidade e as parcelas em ouro; o lugar em azul', () {
    const text = 'Abasteci 200 reais no posto Shell em três vezes';
    expect(marked(text, MarkKind.amount), ['200 reais', 'três vezes']);
    expect(marked(text, MarkKind.place), ['posto Shell']);
  });

  test('nome de lugar com "da" fica inteiro', () {
    const text = 'Almocei no Restaurante da Maria, 32 reais, no Pix';
    expect(marked(text, MarkKind.place), ['Restaurante da Maria']);
    expect(marked(text, MarkKind.amount), ['32 reais']);
  });

  test('"um tênis" é artigo, não valor; "3x" é parcela', () {
    const text = 'Comprei um tênis de 600 no crédito em 3x';
    expect(marked(text, MarkKind.amount), ['600', '3x']);
  });

  test('dicas acendem conforme a frase tem quanto, onde, quando e parcelas', () {
    final empty = hintsFor('');
    expect([empty.amount, empty.place, empty.when, empty.recurring], everyElement(isFalse));

    final some = hintsFor('Gastei 45 no posto Shell ontem');
    expect(some.amount, isTrue);
    expect(some.place, isTrue);
    expect(some.when, isTrue);
    expect(some.recurring, isFalse);

    expect(hintsFor('Assinei a Netflix, 55,90 por mês').recurring, isTrue);
    expect(hintsFor('Comprei um fone em 5 vezes').recurring, isTrue);
  });
}
