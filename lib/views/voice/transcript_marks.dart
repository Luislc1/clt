/// Destaques da transcrição na tela de gravação: valores e parcelas em ouro, o lugar em azul
/// ("Abasteci **200 reais** no *posto Shell* em **três vezes**"). Só visual: quem entende de
/// verdade é a IA. Funções puras, testadas em test/transcript_marks_test.dart.
library;

enum MarkKind { plain, amount, place }

class TranscriptMark {
  const TranscriptMark(this.text, this.kind);
  final String text;
  final MarkKind kind;

  @override
  bool operator ==(Object other) =>
      other is TranscriptMark && other.text == text && other.kind == kind;

  @override
  int get hashCode => Object.hash(text, kind);

  @override
  String toString() => '${kind.name}("$text")';
}

/// O que a frase já tem, para acender as dicas ("Quanto", "Onde", "Quando", "Parcelas").
class TranscriptHints {
  const TranscriptHints({
    required this.amount,
    required this.place,
    required this.when,
    required this.recurring,
  });
  final bool amount;
  final bool place;
  final bool when;
  final bool recurring;
}

const _numberWords = {
  'um', 'uma', 'dois', 'duas', 'três', 'tres', 'quatro', 'cinco', 'seis', 'sete', 'oito', //
  'nove', 'dez', 'onze', 'doze', 'treze', 'quatorze', 'catorze', 'quinze', 'dezesseis',
  'dezessete', 'dezoito', 'dezenove', 'vinte', 'trinta', 'quarenta', 'cinquenta', 'sessenta',
  'setenta', 'oitenta', 'noventa', 'cem', 'cento', 'duzentos', 'trezentos', 'quatrocentos',
  'quinhentos', 'seiscentos', 'setecentos', 'oitocentos', 'novecentos', 'mil', 'meia',
};

const _units = {
  'real', 'reais', 'conto', 'contos', 'pila', 'centavo', 'centavos', 'mil', 'vez', 'vezes', //
  'x', 'parcela', 'parcelas', 'r\$',
};

const _placePrepositions = {'no', 'na', 'nos', 'nas', 'pelo', 'pela', 'do', 'da'};

/// Palavras que viram lugar mesmo minúsculas ("no posto", "na farmácia").
const _placeNouns = {
  'posto', 'mercado', 'supermercado', 'farmácia', 'farmacia', 'padaria', 'restaurante', //
  'lanchonete', 'loja', 'shopping', 'feira', 'bar', 'açougue', 'acougue', 'academia',
  'ifood', 'uber', 'amazon', 'shopee', 'netflix', 'spotify', 'hospital', 'clínica', 'clinica',
};

/// Palavras que não são lugar mesmo depois de "no/na" ("no crédito", "no pix").
const _notPlace = {
  'crédito', 'credito', 'débito', 'debito', 'pix', 'cartão', 'cartao', 'dinheiro', 'boleto', //
  'mês', 'mes', 'dia', 'valor', 'total',
};

/// Ligam partes de um nome de lugar ("Restaurante da Maria", "Casa do Pão").
const _connectors = {'da', 'do', 'de', 'das', 'dos'};

bool _isCapital(String t) => t.isNotEmpty && t[0] != t[0].toLowerCase();

final _numeric = RegExp(r'^(r\$)?\d+([.,]\d+)*(x)?$', caseSensitive: false);
final _word = RegExp(r'[\wÀ-ÿ$]+(?:[.,]\d+)*|[^\wÀ-ÿ$]+', unicode: true);

bool _isNumber(String w) => _numeric.hasMatch(w) || _numberWords.contains(w.toLowerCase());

bool _isWord(String t) => RegExp(r'[\wÀ-ÿ$]', unicode: true).hasMatch(t);

/// Divide a frase em trechos comuns, de valor e de lugar.
List<TranscriptMark> markTranscript(String text) {
  final tokens = [for (final m in _word.allMatches(text)) m.group(0)!];
  final kinds = List<MarkKind>.filled(tokens.length, MarkKind.plain);
  final words = [
    for (var i = 0; i < tokens.length; i++)
      if (_isWord(tokens[i])) i,
  ];
  String w(int k) => tokens[words[k]].toLowerCase();

  // Valores: números (e "e" entre números: "cento e oitenta e dois") e a unidade logo depois.
  for (var k = 0; k < words.length; k++) {
    if (!_isNumber(w(k))) continue;
    // "um tênis", "uma blusa": artigo, não valor (a não ser "um real", "uma parcela").
    if ((w(k) == 'um' || w(k) == 'uma') &&
        !(k + 1 < words.length && (_units.contains(w(k + 1)) || _isNumber(w(k + 1))))) {
      continue;
    }
    var end = k;
    while (end + 1 < words.length) {
      final next = w(end + 1);
      if (_isNumber(next) || _units.contains(next)) {
        end++;
      } else if (next == 'e' && end + 2 < words.length && _isNumber(w(end + 2))) {
        end += 2;
      } else if ((next == 'por' || next == 'ao') &&
          end + 2 < words.length &&
          (w(end + 2) == 'mês' || w(end + 2) == 'mes')) {
        end += 2;
      } else {
        break;
      }
    }
    for (var i = words[k]; i <= words[end]; i++) {
      kinds[i] = MarkKind.amount;
    }
    k = end;
  }

  // Lugar: depois de "no/na/pelo…", palavras com maiúscula ou nomes de lugar comuns.
  for (var k = 0; k + 1 < words.length; k++) {
    if (!_placePrepositions.contains(w(k))) continue;
    var end = k;
    while (end + 1 < words.length && end - k < 3) {
      final raw = tokens[words[end + 1]];
      final lower = raw.toLowerCase();
      if (kinds[words[end + 1]] != MarkKind.plain || _notPlace.contains(lower)) break;
      if (_isCapital(raw) || _placeNouns.contains(lower)) {
        end++;
      } else if (end > k &&
          _connectors.contains(lower) &&
          end + 2 < words.length &&
          _isCapital(tokens[words[end + 2]])) {
        end += 2; // "Restaurante da Maria"
      } else {
        break;
      }
    }
    if (end == k) continue;
    for (var i = words[k + 1]; i <= words[end]; i++) {
      kinds[i] = MarkKind.place;
    }
    k = end;
  }

  // Junta tokens vizinhos do mesmo tipo (o espaço entre dois destacados fica destacado).
  final out = <TranscriptMark>[];
  for (var i = 0; i < tokens.length; i++) {
    var kind = kinds[i];
    if (!_isWord(tokens[i]) &&
        i > 0 &&
        i + 1 < tokens.length &&
        kinds[i - 1] == kinds[i + 1] &&
        kinds[i - 1] != MarkKind.plain) {
      kind = kinds[i - 1];
    }
    if (out.isNotEmpty && out.last.kind == kind) {
      out[out.length - 1] = TranscriptMark(out.last.text + tokens[i], kind);
    } else {
      out.add(TranscriptMark(tokens[i], kind));
    }
  }
  return out;
}

final _when = RegExp(
  r'\b(hoje|ontem|anteontem|amanh[ãa]|segunda|ter[çc]a|quarta|quinta|sexta|s[áa]bado|domingo|dia \d+)\b',
  caseSensitive: false,
  unicode: true,
);
final _recurring = RegExp(
  r'(\bvezes\b|\bparcela|\bparcelad|\d+\s?x\b|por m[êe]s|todo m[êe]s|todo dia|mensal|assinatura|assinei)',
  caseSensitive: false,
  unicode: true,
);

TranscriptHints hintsFor(String text, [List<TranscriptMark>? marks]) {
  final m = marks ?? markTranscript(text);
  return TranscriptHints(
    amount: m.any((x) => x.kind == MarkKind.amount),
    place: m.any((x) => x.kind == MarkKind.place),
    when: _when.hasMatch(text),
    recurring: _recurring.hasMatch(text),
  );
}
