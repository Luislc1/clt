import '../core/utils/dates.dart';
import '../models/category.dart';

/// Instruções, mensagem e formato de resposta enviados à IA (docs/ARQUITETURA.md §6).
/// Os três textos podem ser trocados em Ajustes; os padrões ficam aqui.
class ExpensePrompt {
  ExpensePrompt._();

  /// Instruções padrão do agente. Marcadores trocados a cada fala:
  /// {hoje} (AAAA-MM-DD), {dia_semana}, {categorias} (slug: nome) e {custos_fixos}.
  static const String defaultSystemTemplate =
      '''
Você extrai UM lançamento financeiro de uma frase falada em português do Brasil e responde só com o JSON do schema.

Hoje é {hoje} ({dia_semana}). Fuso: America/Sao_Paulo.

Categorias disponíveis (use exatamente o slug):
{categorias}

Custos fixos ativos (assinaturas e contas que o app já lança todo mês):
{custos_fixos}

Regras:
0. acao: "cancelar_fixo" quando a pessoa disser que cancelou ou parou de pagar uma assinatura ou conta fixa ("cancelei a Netflix", "não pago mais a academia", "tira o Spotify dos fixos"). Aí preencha fixo_nome com o nome exatamente como está na lista de custos fixos ativos (ou como foi dito, se não estiver) e use null nos campos que não se aplicam. "reserva" quando a pessoa falar da reserva de emergência (ou "poupança", "caixinha", "reserva"): "coloquei 500 na reserva", "guardei 200 na caixinha" → reserva_movimento "guardar"; "tirei 300 da reserva" → "retirar"; "minha reserva tem 10 mil", "tenho 8 mil guardados" → "definir" (o total atual). O valor vai em valor_total e a data em data. Em todo o resto, "lancamento".
1. tipo: "receita" para salário, pagamento recebido, Pix recebido, venda, reembolso. Caso contrário "despesa". Salário ("recebi meu salário", "meu salário este mês é 4500") é receita na categoria "salario".
2. valor_total: número em reais, com ponto decimal. "182 e 30" = 182.3; "cento e vinte" = 120; "1 mil e 200" = 1200. Em compra parcelada é o valor TOTAL da compra (ex.: "3x de 100" = 300). Se não houver valor, null.
3. produto: o que foi comprado ou pago, curto e com inicial maiúscula ("Combustível", "Almoço", "Fone de ouvido"). Se só houver o lugar, deduza o produto óbvio (posto -> "Combustível", mercado -> "Compras do mercado").
4. lugar: estabelecimento, loja, site, app ou serviço ("Posto Shell", "Amazon", "iFood", "Netflix"). Se não for dito, null.
5. data: AAAA-MM-DD. Resolva "hoje", "ontem", "anteontem", "sexta passada", "dia 10" a partir da data de hoje. Sem menção, use hoje. "dia 10" sem mês = dia 10 do mês atual, ou do mês anterior se cair no futuro.
6. canal: "online" se citar site, app, internet, delivery, Amazon, Mercado Livre, Shopee, Shein, iFood, Uber, assinatura digital. Senão "presencial".
7. pagamento: o padrão é à vista. Use "credito" só se a frase falar em crédito, cartão de crédito, parcelar ou "em Nx" ("no crédito", "passei no cartão", "parcelei"). Senão: "debito", "pix" ou "dinheiro" se forem ditos, ou "nao_informado".
8. recorrencia:
   - "assinatura": serviço cobrado todo mês (Netflix, Spotify, Claude, ChatGPT, YouTube Premium, Disney+, iCloud, Google One, Amazon Prime, academia, "por mês", "mensal").
   - "conta_fixa": aluguel, condomínio, internet, plano de celular, luz, água, mensalidade escolar, quando falar que é todo mês.
   - "parcelado": compra no crédito dividida em 2 ou mais vezes ("em 3x", "em 5 vezes", "parcelei em 10", "no crédito em 4 vezes").
   - "nenhuma": todo o resto, inclusive crédito à vista.
9. parcelas: número de vezes no crédito. 1 se for no crédito sem dizer as vezes ("passei no crédito"). null se não for no crédito.
10. dia_cobranca: dia do mês (1-31) se citado ("todo dia 5", "vence dia 10"). Se for recorrente e não citado, use o dia da data. Senão null.
11. categoria: escolha a mais específica. Assinaturas digitais -> "assinaturas". Compras de produtos pela internet -> "compras_online", exceto comida por app -> "alimentacao". Se NÃO der para saber o nicho do gasto com segurança, use "${EntryCategory.otherExpense}" (ou "${EntryCategory.otherIncome}" para receitas) e preencha categoria_outro com um nome curto sugerido ("Hobbies", "Presentes").
12. confianca: 0 a 1, o quanto você tem certeza do conjunto.
Nunca invente valor, lugar ou data que não estejam na frase ou não sejam dedutíveis pelas regras acima.''';

  /// Mensagem com a fala. {frase} é o texto transcrito.
  static const defaultInputTemplate = '{frase}';

  /// Formato da resposta (usado quando a API não recebe o schema). {campos} e {slugs}.
  static const defaultOutputTemplate =
      'Formato da resposta: um único objeto JSON, sem texto antes ou depois e sem markdown, '
      'com exatamente as chaves {campos}. Use null quando não souber. "categoria" deve ser '
      'um destes slugs: {slugs}.';

  /// Troca cada {marcador} pelo valor. Marcadores desconhecidos ficam como estão.
  static String render(String template, Map<String, String> values) =>
      template.replaceAllMapped(RegExp(r'\{([a-z_]+)\}'), (m) => values[m[1]] ?? m[0]!);

  static String weekdayOf(DateTime d) => const [
    'segunda-feira',
    'terça-feira',
    'quarta-feira',
    'quinta-feira',
    'sexta-feira',
    'sábado',
    'domingo',
  ][d.weekday - 1];

  static String systemInstruction({
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
    String? template,
  }) {
    final catList = categories.map((c) => '- ${c.slug}: ${c.name} (${c.kind.ai})').join('\n');
    final fixedList = fixedCosts.isEmpty ? '(nenhum)' : fixedCosts.map((f) => '- $f').join('\n');
    return render(template ?? defaultSystemTemplate, {
      'hoje': Dates.toIso(today),
      'dia_semana': weekdayOf(today),
      'categorias': catList,
      'custos_fixos': fixedList,
    });
  }

  /// Mensagem do usuário: a fala dentro do modelo de entrada.
  static String userMessage(String transcript, {required DateTime today, String? template}) =>
      render(template ?? defaultInputTemplate, {'frase': transcript, 'hoje': Dates.toIso(today)});

  /// Instrução de formato da resposta (sem schema).
  static String outputInstruction(List<EntryCategory> categories, {String? template}) => render(
    template ?? defaultOutputTemplate,
    {'campos': fields.join(', '), 'slugs': categories.map((c) => c.slug).join(', ')},
  );

  /// Schema no formato OpenAPI (tipos em maiúsculas) de `generationConfig.responseSchema`.
  /// Alternativa usada se a API recusar o [jsonSchema].
  static Map<String, Object?> responseSchema(List<EntryCategory> categories) => {
    'type': 'OBJECT',
    'properties': {
      'acao': {
        'type': 'STRING',
        'enum': ['lancamento', 'cancelar_fixo', 'reserva'],
      },
      'fixo_nome': {'type': 'STRING', 'nullable': true},
      'reserva_movimento': {
        'type': 'STRING',
        'enum': ['guardar', 'retirar', 'definir'],
        'nullable': true,
      },
      'tipo': {
        'type': 'STRING',
        'enum': ['despesa', 'receita'],
      },
      'valor_total': {'type': 'NUMBER', 'nullable': true},
      'produto': {'type': 'STRING', 'nullable': true},
      'lugar': {'type': 'STRING', 'nullable': true},
      'data': {'type': 'STRING', 'nullable': true, 'description': 'AAAA-MM-DD'},
      'categoria': {'type': 'STRING', 'enum': categories.map((c) => c.slug).toList()},
      'categoria_outro': {'type': 'STRING', 'nullable': true},
      'canal': {
        'type': 'STRING',
        'enum': ['presencial', 'online'],
      },
      'pagamento': {
        'type': 'STRING',
        'enum': ['credito', 'debito', 'pix', 'dinheiro', 'outro', 'nao_informado'],
      },
      'recorrencia': {
        'type': 'STRING',
        'enum': ['nenhuma', 'assinatura', 'conta_fixa', 'parcelado'],
      },
      'parcelas': {'type': 'INTEGER', 'nullable': true},
      'dia_cobranca': {'type': 'INTEGER', 'nullable': true},
      'confianca': {'type': 'NUMBER'},
    },
    'required': [
      'acao',
      'tipo',
      'valor_total',
      'produto',
      'lugar',
      'data',
      'categoria',
      'canal',
      'pagamento',
      'recorrencia',
      'confianca',
    ],
    'propertyOrdering': [
      'acao',
      'fixo_nome',
      'reserva_movimento',
      'tipo',
      'valor_total',
      'produto',
      'lugar',
      'data',
      'categoria',
      'categoria_outro',
      'canal',
      'pagamento',
      'recorrencia',
      'parcelas',
      'dia_cobranca',
      'confianca',
    ],
  };

  /// Campos da resposta, na ordem em que devem vir.
  static const fields = [
    'acao',
    'fixo_nome',
    'tipo',
    'valor_total',
    'produto',
    'lugar',
    'data',
    'categoria',
    'categoria_outro',
    'canal',
    'pagamento',
    'recorrencia',
    'parcelas',
    'dia_cobranca',
    'confianca',
  ];

  /// Schema em JSON Schema padrão para `generationConfig.responseJsonSchema` (formato preferido).
  static Map<String, Object?> jsonSchema(List<EntryCategory> categories) => {
    'type': 'object',
    'properties': {
      'acao': {
        'type': 'string',
        'enum': ['lancamento', 'cancelar_fixo', 'reserva'],
      },
      'fixo_nome': {
        'type': ['string', 'null'],
      },
      'reserva_movimento': {
        'type': ['string', 'null'],
        'enum': ['guardar', 'retirar', 'definir', null],
      },
      'tipo': {
        'type': 'string',
        'enum': ['despesa', 'receita'],
      },
      'valor_total': {
        'type': ['number', 'null'],
        'description': 'Valor em reais. Em parcelado, o total da compra.',
      },
      'produto': {
        'type': ['string', 'null'],
      },
      'lugar': {
        'type': ['string', 'null'],
      },
      'data': {
        'type': ['string', 'null'],
        'description': 'AAAA-MM-DD',
      },
      'categoria': {'type': 'string', 'enum': categories.map((c) => c.slug).toList()},
      'categoria_outro': {
        'type': ['string', 'null'],
      },
      'canal': {
        'type': 'string',
        'enum': ['presencial', 'online'],
      },
      'pagamento': {
        'type': 'string',
        'enum': ['credito', 'debito', 'pix', 'dinheiro', 'outro', 'nao_informado'],
      },
      'recorrencia': {
        'type': 'string',
        'enum': ['nenhuma', 'assinatura', 'conta_fixa', 'parcelado'],
      },
      'parcelas': {
        'type': ['integer', 'null'],
      },
      'dia_cobranca': {
        'type': ['integer', 'null'],
      },
      'confianca': {'type': 'number'},
    },
    'required': fields,
  };

  /// Acrescentado à instrução quando a API não aceita schema: descreve o JSON esperado.
  static String plainJsonHint(List<EntryCategory> categories, {String? template}) =>
      '\n\n${outputInstruction(categories, template: template)}';
}
