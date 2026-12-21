import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../models/category.dart';
import '../models/entry_draft.dart';
import '../models/enums.dart';
import 'expense_prompt.dart';

/// Erro com mensagem pronta para o usuário (docs/ARQUITETURA.md §6). Nunca contém a chave.
class GeminiException implements Exception {
  const GeminiException(this.userMessage, {this.statusCode, this.isAuthError = false});
  final String userMessage;
  final int? statusCode;

  /// Chave inválida ou sem permissão: a View deve levar o usuário à tela da chave.
  final bool isAuthError;
  @override
  String toString() => 'GeminiException($statusCode): $userMessage';
}

/// Chamada REST ao Gemini com a chave do próprio usuário (header, nunca na URL).
class GeminiService {
  GeminiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _base = 'https://generativelanguage.googleapis.com/v1beta';
  static const _timeout = Duration(seconds: 20);

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'x-goog-api-key': apiKey,
  };

  /// Testa a chave listando modelos (RF-01).
  Future<void> testKey(String apiKey) async {
    final res = await _send(
      () => _client.get(Uri.parse('$_base/models?pageSize=1'), headers: _headers(apiKey)),
    );
    _throwIfError(res);
  }

  /// Transforma a frase transcrita num rascunho validado (RN-10).
  Future<EntryDraft> parseExpense({
    required String apiKey,
    required String model,
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
  }) async {
    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': ExpensePrompt.systemInstruction(today: today, categories: categories)},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': transcript},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'responseMimeType': 'application/json',
        'responseSchema': ExpensePrompt.responseSchema(categories),
      },
    });

    final res = await _send(
      () => _client.post(
        Uri.parse('$_base/models/$model:generateContent'),
        headers: _headers(apiKey),
        body: body,
      ),
    );
    _throwIfError(res);

    final Map<String, Object?> json;
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, Object?>;
      final candidates = decoded['candidates'] as List?;
      final parts = ((candidates?.first as Map?)?['content'] as Map?)?['parts'] as List?;
      final text = (parts?.first as Map?)?['text'] as String?;
      if (text == null) throw const FormatException('sem texto');
      json = jsonDecode(text) as Map<String, Object?>;
    } catch (_) {
      throw const GeminiException('Não entendi esse gasto. Tente falar de outro jeito.');
    }
    return _toDraft(json, transcript: transcript, today: today, categories: categories);
  }

  EntryDraft _toDraft(
    Map<String, Object?> j, {
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
  }) {
    final type = EntryType.fromAi(j['tipo'] as String?);
    final slugs = categories.map((c) => c.slug).toSet();
    var slug = j['categoria'] as String?;
    if (slug == null || !slugs.contains(slug)) {
      slug = type == EntryType.income ? EntryCategory.otherIncome : EntryCategory.otherExpense;
    }
    // Receita nunca é recorrente no MVP (assinaturas, contas e parcelas são despesas).
    final recurrence = type == EntryType.income
        ? RecurrenceKind.none
        : RecurrenceKind.fromAi(j['recorrencia'] as String?);
    final installments = (j['parcelas'] as num?)?.toInt();
    final billingDay = (j['dia_cobranca'] as num?)?.toInt();
    final date = Dates.tryParseIso(j['data'] as String?) ?? today;

    String? clean(Object? v) {
      final s = (v as String?)?.trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final isOther = slug == EntryCategory.otherExpense || slug == EntryCategory.otherIncome;

    return EntryDraft(
      type: type,
      amountCents: Money.fromReais(j['valor_total'] as num?),
      description: clean(j['produto']),
      place: clean(j['lugar']),
      date: date,
      categorySlug: slug,
      customCategory: isOther ? clean(j['categoria_outro']) : null,
      channel: Channel.fromAi(j['canal'] as String?),
      paymentMethod: PaymentMethod.fromAi(j['pagamento'] as String?),
      recurrence: recurrence,
      installments: recurrence == RecurrenceKind.installment && installments != null
          ? installments.clamp(2, 48)
          : null,
      billingDay: recurrence.isRecurring
          ? (billingDay != null && billingDay >= 1 && billingDay <= 31 ? billingDay : date.day)
          : null,
      transcript: transcript,
      source: EntrySource.voice,
      confidence: (j['confianca'] as num?)?.toDouble(),
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(_timeout);
    } on TimeoutException {
      throw const GeminiException(
        'A IA demorou para responder. Tente de novo ou lance manualmente.',
      );
    } on SocketException {
      throw const GeminiException('Sem conexão com a internet. Lance manualmente.');
    } on http.ClientException {
      throw const GeminiException(
        'Não foi possível falar com a IA. Tente de novo ou lance manualmente.',
      );
    }
  }

  void _throwIfError(http.Response res) {
    final code = res.statusCode;
    if (code >= 200 && code < 300) return;
    final body = res.body.toLowerCase();
    if (code == 401 || code == 403 || (code == 400 && body.contains('api key'))) {
      throw GeminiException(
        'Chave da API inválida. Confira em Ajustes.',
        statusCode: code,
        isAuthError: true,
      );
    }
    if (code == 404) {
      throw GeminiException('Modelo indisponível. Troque o modelo em Ajustes.', statusCode: code);
    }
    if (code == 429) {
      throw GeminiException(
        'Limite de uso da API atingido. Tente mais tarde ou lance manualmente.',
        statusCode: code,
      );
    }
    throw GeminiException(
      'Não foi possível falar com a IA. Tente de novo ou lance manualmente.',
      statusCode: code,
    );
  }
}
