import '../core/utils/dates.dart';
import '../models/category.dart';

/// Instrução de sistema e schema de resposta enviados ao Gemini (docs/ARQUITETURA.md §6).
class ExpensePrompt {
  ExpensePrompt._();

  static String systemInstruction({
    required DateTime today,
    required List<EntryCategory> categories,
  }) {
    final weekday = const [
      'segunda-feira',
      'terça-feira',
      'quarta-feira',
      'quinta-feira',
      'sexta-feira',
      'sábado',
      'domingo',
    ][today.weekday - 1];
    final catList = categories.map((c) => '- ${c.slug}: ${c.name} (${c.kind.ai})').join('\n');

    return '''
Você extrai UM lançamento financeiro de uma frase falada em português do Brasil e responde só com o JSON do schema.

Hoje é ${Dates.toIso(today)} ($weekday). Fuso: America/Sao_Paulo.

Categorias disponíveis (use exatamente o slug):
$catList

Regras:
1. tipo: "receita" para salário, pagamento recebido, Pix recebido, venda, reembolso. Caso contrário "despesa".
2. valor_total: número em reais, com ponto decimal. "182 e 30" = 182.3; "cento e vinte" = 120; "1 mil e 200" = 1200. Em compra parcelada é o valor TOTAL da compra (ex.: "3x de 100" = 300). Se não houver valor, null.
3. produto: o que foi comprado ou pago, curto e com inicial maiúscula ("Combustível", "Almoço", "Fone de ouvido"). Se só houver o lugar, deduza o produto óbvio (posto -> "Combustível", mercado -> "Compras do mercado").
4. lugar: estabelecimento, loja, site, app ou serviço ("Posto Shell", "Amazon", "iFood", "Netflix"). Se não for dito, null.
5. data: AAAA-MM-DD. Resolva "hoje", "ontem", "anteontem", "sexta passada", "dia 10" a partir da data de hoje. Sem menção, use hoje. "dia 10" sem mês = dia 10 do mês atual, ou do mês anterior se cair no futuro.
6. canal: "online" se citar site, app, internet, delivery, Amazon, Mercado Livre, Shopee, Shein, iFood, Uber, assinatura digital. Senão "presencial".
7. pagamento: credito, debito, pix, dinheiro, outro ou nao_informado.
8. recorrencia:
   - "assinatura": serviço cobrado todo mês (Netflix, Spotify, Claude, ChatGPT, YouTube Premium, Disney+, iCloud, Google One, Amazon Prime, academia, "por mês", "mensal").
   - "conta_fixa": aluguel, condomínio, internet, plano de celular, luz, água, mensalidade escolar, quando falar que é todo mês.
   - "parcelado": "em 3x", "em 5 vezes", "parcelei em 10".
   - "nenhuma": todo o resto.
9. parcelas: inteiro só quando recorrencia = parcelado; senão null.
10. dia_cobranca: dia do mês (1-31) se citado ("todo dia 5", "vence dia 10"). Se for recorrente e não citado, use o dia da data. Senão null.
11. categoria: escolha a mais específica. Assinaturas digitais -> "assinaturas". Compras de produtos pela internet -> "compras_online", exceto comida por app -> "alimentacao". Se NÃO der para saber o nicho do gasto com segurança, use "${EntryCategory.otherExpense}" (ou "${EntryCategory.otherIncome}" para receitas) e preencha categoria_outro com um nome curto sugerido ("Hobbies", "Presentes").
12. confianca: 0 a 1, o quanto você tem certeza do conjunto.
Nunca invente valor, lugar ou data que não estejam na frase ou não sejam dedutíveis pelas regras acima.''';
  }

  /// Schema no formato OpenAPI aceito por `generationConfig.responseSchema`.
  static Map<String, Object?> responseSchema(List<EntryCategory> categories) => {
    'type': 'OBJECT',
    'properties': {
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
}
