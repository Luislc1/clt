import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../models/category.dart';
import '../models/entry_draft.dart';
import '../models/reserve_movement.dart';
import '../models/enums.dart';
import 'expense_prompt.dart';

/// Erro com mensagem pronta para o usuário (docs/ARQUITETURA.md §6). Nunca contém a chave.
class GeminiException implements Exception {
  const GeminiException(this.userMessage, {this.statusCode, this.isAuthError = false, this.detail});

  final String userMessage;
  final int? statusCode;

  /// Chave inválida ou sem permissão: a View deve levar o usuário à tela da chave.
  final bool isAuthError;

  /// Detalhe técnico para diagnóstico (código HTTP e mensagem do Google), sem a chave.
  final String? detail;

  /// Créditos pré-pagos da conta de cobrança esgotados (HTTP 402).
  bool get isBillingError => statusCode == 402;

  /// O usuário precisa trocar a chave (ou a conta dela): chave inválida ou sem créditos.
  bool get needsNewKey => isAuthError || isBillingError;

  @override
  String toString() => 'GeminiException($statusCode): $userMessage';
}

/// Formatos de saída estruturada, tentados nesta ordem. Se a API recusar um com HTTP 400,
/// o serviço tenta o próximo e passa a usar o que funcionou.
enum GeminiOutputMode {
  /// `responseJsonSchema` com JSON Schema padrão (formato atual da API).
  jsonSchema,

  /// `responseSchema` no formato OpenAPI (formato antigo).
  openApiSchema,

  /// Só `responseMimeType: application/json`; o formato vai descrito na instrução.
  plainJson,
}

/// Chamada REST ao Gemini com a chave do próprio usuário (header, nunca na URL).
class GeminiService {
  GeminiService({http.Client? client, this.retryDelay = const Duration(milliseconds: 800)})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Espera antes de repetir uma chamada que falhou com 5xx (IA sobrecarregada).
  final Duration retryDelay;

  static const _base = 'https://generativelanguage.googleapis.com/v1beta';
  static const _timeout = Duration(seconds: 20);

  GeminiOutputMode? _workingMode;

  /// Formato que a API aceitou na última chamada bem-sucedida.
  GeminiOutputMode? get workingMode => _workingMode;

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'x-goog-api-key': apiKey,
  };

  /// Testa a chave listando modelos (RF-01). Com [model], faz também uma chamada mínima
  /// para pegar créditos esgotados (HTTP 402), que a listagem de modelos não acusa.
  /// Outros erros dessa chamada (modelo errado, cota) não impedem salvar a chave.
  Future<void> testKey(String apiKey, {String? model}) async {
    final res = await _send(
      () => _client.get(Uri.parse('$_base/models?pageSize=1'), headers: _headers(apiKey)),
      apiKey,
    );
    _throwIfError(res, apiKey);
    if (model == null || model.trim().isEmpty) return;

    final modelId = model.trim().replaceFirst(RegExp(r'^models/'), '');
    try {
      final probe = await _send(
        () => _client.post(
          Uri.parse('$_base/models/$modelId:generateContent'),
          headers: _headers(apiKey),
          body: jsonEncode({
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': 'Responda apenas: ok'},
                ],
              },
            ],
          }),
        ),
        apiKey,
      );
      if (probe.statusCode == 402 || _isAuthError(probe)) throw _errorFor(probe, apiKey);
    } on GeminiException catch (e) {
      if (e.needsNewKey) rethrow;
    }
  }

  /// Transforma a frase transcrita num rascunho validado (RN-10).
  Future<EntryDraft> parseExpense({
    required String apiKey,
    required String model,
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
  }) async {
    final modelId = model.trim().replaceFirst(RegExp(r'^models/'), '');
    final uri = Uri.parse('$_base/models/$modelId:generateContent');
    final modes = GeminiOutputMode.values.sublist(_workingMode?.index ?? 0);

    GeminiException? rejected;
    for (final mode in modes) {
      final body = jsonEncode(
        _requestBody(
          mode,
          transcript: transcript,
          today: today,
          categories: categories,
          fixedCosts: fixedCosts,
        ),
      );
      final res = await _postWithRetry(uri, apiKey, body);
      if (res.statusCode == 400 && !_isAuthError(res)) {
        // Formato recusado (ex.: campo de schema não suportado): tenta o próximo.
        rejected = _errorFor(res, apiKey);
        continue;
      }
      _throwIfError(res, apiKey);
      final json = _decodeJson(res);
      _workingMode = mode;
      return _toDraft(json, transcript: transcript, today: today, categories: categories);
    }
    throw rejected!;
  }

  Map<String, Object?> _requestBody(
    GeminiOutputMode mode, {
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
    List<String> fixedCosts = const [],
  }) {
    var instruction = ExpensePrompt.systemInstruction(
      today: today,
      categories: categories,
      fixedCosts: fixedCosts,
    );
    if (mode == GeminiOutputMode.plainJson) instruction += ExpensePrompt.plainJsonHint(categories);
    return {
      'systemInstruction': {
        'parts': [
          {'text': instruction},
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
      // Sem `temperature`: depreciado nos modelos Gemini 3.x.
      'generationConfig': {
        'responseMimeType': 'application/json',
        if (mode == GeminiOutputMode.jsonSchema)
          'responseJsonSchema': ExpensePrompt.jsonSchema(categories),
        if (mode == GeminiOutputMode.openApiSchema)
          'responseSchema': ExpensePrompt.responseSchema(categories),
      },
    };
  }

  Future<http.Response> _postWithRetry(Uri uri, String apiKey, String body) async {
    Future<http.Response> post() =>
        _send(() => _client.post(uri, headers: _headers(apiKey), body: body), apiKey);
    final res = await post();
    if (!_isTransient(res.statusCode)) return res;
    await Future<void>.delayed(retryDelay);
    return post();
  }

  static bool _isTransient(int code) => code == 500 || code == 502 || code == 503 || code == 504;

  /// Lê o texto da resposta (ignorando partes de raciocínio) e extrai o objeto JSON.
  Map<String, Object?> _decodeJson(http.Response res) {
    const notUnderstood = 'Não entendi esse gasto. Tente falar de outro jeito.';
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw const GeminiException(notUnderstood, detail: 'Resposta da API não é JSON');
    }
    if (decoded is! Map) {
      throw const GeminiException(notUnderstood, detail: 'Resposta da API inesperada');
    }
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      final block = (decoded['promptFeedback'] as Map?)?['blockReason'];
      throw GeminiException(
        'A IA não respondeu a esse pedido. Tente falar de outro jeito.',
        detail: block == null ? 'Resposta sem candidatos' : 'Bloqueado: $block',
      );
    }
    final candidate = candidates.first as Map;
    final parts = (candidate['content'] as Map?)?['parts'];
    final text = (parts is List ? parts : const [])
        .whereType<Map>()
        .where((p) => p['thought'] != true)
        .map((p) => p['text'])
        .whereType<String>()
        .join();
    final json = extractJsonObject(text);
    if (json == null) {
      throw GeminiException(notUnderstood, detail: 'finishReason: ${candidate['finishReason']}');
    }
    return json;
  }

  /// Extrai o primeiro objeto JSON de um texto (aceita cercas de markdown em volta).
  static Map<String, Object?>? extractJsonObject(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    try {
      final value = jsonDecode(text.substring(start, end + 1));
      return value is Map<String, Object?> ? value : null;
    } catch (_) {
      return null;
    }
  }

  EntryDraft _toDraft(
    Map<String, Object?> j, {
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
  }) {
    String? clean(Object? v) {
      final s = (v is String ? v : null)?.trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final action = DraftAction.fromAi(j['acao'] as String?);
    if (action == DraftAction.reserve) {
      final raw = j['valor_total'];
      final cents = Money.fromReais(raw is num ? raw : null);
      return EntryDraft(
        action: DraftAction.reserve,
        reserveMove: ReserveMove.fromAi(j['reserva_movimento'] as String?),
        amountCents: (cents != null && cents > 0) ? cents : null,
        date: Dates.tryParseIso(j['data'] as String?) ?? today,
        transcript: transcript,
        source: EntrySource.voice,
      );
    }
    if (action == DraftAction.cancelFixed) {
      return EntryDraft(
        action: DraftAction.cancelFixed,
        fixedName: clean(j['fixo_nome']) ?? clean(j['lugar']) ?? clean(j['produto']),
        transcript: transcript,
        source: EntrySource.voice,
      );
    }

    final type = EntryType.fromAi(j['tipo'] as String?);
    final slugs = categories.map((c) => c.slug).toSet();
    var slug = j['categoria'] as String?;
    if (slug == null || !slugs.contains(slug)) {
      slug = type == EntryType.income ? EntryCategory.otherIncome : EntryCategory.otherExpense;
    }
    // Receita nunca é recorrente nem no crédito (assinaturas, contas e parcelas são despesas).
    var recurrence = type == EntryType.income
        ? RecurrenceKind.none
        : RecurrenceKind.fromAi(j['recorrencia'] as String?);
    var payment = type == EntryType.income ? null : PaymentMethod.fromAi(j['pagamento'] as String?);
    final installments = (j['parcelas'] as num?)?.toInt();
    final billingDay = (j['dia_cobranca'] as num?)?.toInt();

    // Padrão é à vista. Parcelado é sempre no crédito; crédito em 2x ou mais vira parcelado.
    if (recurrence == RecurrenceKind.installment) payment = PaymentMethod.credit;
    if (payment == PaymentMethod.credit &&
        recurrence == RecurrenceKind.none &&
        (installments ?? 1) >= 2) {
      recurrence = RecurrenceKind.installment;
    }
    final date = Dates.tryParseIso(j['data'] as String?) ?? today;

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
      paymentMethod: payment,
      recurrence: recurrence,
      installments: recurrence == RecurrenceKind.installment
          ? (installments ?? 2).clamp(2, 48)
          : null,
      billingDay: recurrence.isRecurring
          ? (billingDay != null && billingDay >= 1 && billingDay <= 31 ? billingDay : date.day)
          : null,
      transcript: transcript,
      source: EntrySource.voice,
      confidence: (j['confianca'] as num?)?.toDouble(),
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() call, String apiKey) async {
    try {
      return await call().timeout(_timeout);
    } on TimeoutException {
      throw const GeminiException(
        'A IA demorou para responder. Tente de novo ou lance manualmente.',
        detail: 'Tempo esgotado (20 s)',
      );
    } on SocketException catch (e) {
      throw GeminiException(
        'Sem conexão com a internet. Lance manualmente.',
        detail: _sanitize(e.message, apiKey),
      );
    } on http.ClientException catch (e) {
      throw GeminiException(
        'Não foi possível falar com a IA. Tente de novo ou lance manualmente.',
        detail: _sanitize(e.message, apiKey),
      );
    }
  }

  static bool _isAuthError(http.Response res) {
    final code = res.statusCode;
    return code == 401 ||
        code == 403 ||
        (code == 400 && res.body.toLowerCase().contains('api key'));
  }

  void _throwIfError(http.Response res, String apiKey) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw _errorFor(res, apiKey);
  }

  GeminiException _errorFor(http.Response res, String apiKey) {
    final code = res.statusCode;
    final detail = _detailOf(res, apiKey);
    if (_isAuthError(res)) {
      return GeminiException(
        'Chave da API inválida ou sem permissão. Confira em Ajustes.',
        statusCode: code,
        isAuthError: true,
        detail: detail,
      );
    }
    final message = switch (code) {
      402 =>
        'Os créditos da sua conta da API acabaram. Adicione créditos no AI Studio ou use '
            'uma chave de um projeto sem cobrança (plano gratuito).',
      404 => 'Modelo indisponível. Troque o modelo em Ajustes.',
      429 => 'Limite de uso da API atingido. Tente mais tarde ou lance manualmente.',
      400 => 'A IA recusou o pedido. Tente de novo ou lance manualmente.',
      >= 500 => 'A IA está instável agora. Tente de novo em instantes ou lance manualmente.',
      _ => 'Não foi possível falar com a IA. Tente de novo ou lance manualmente.',
    };
    return GeminiException(message, statusCode: code, detail: detail);
  }

  /// `HTTP 400 INVALID_ARGUMENT: mensagem do Google`, sem a chave e com tamanho limitado.
  static String _detailOf(http.Response res, String apiKey) {
    String? status;
    String? message;
    try {
      final error = (jsonDecode(utf8.decode(res.bodyBytes)) as Map)['error'] as Map?;
      status = error?['status'] as String?;
      message = error?['message'] as String?;
    } catch (_) {
      final raw = utf8.decode(res.bodyBytes, allowMalformed: true).trim();
      message = raw.isEmpty ? null : raw;
    }
    final text = [
      'HTTP ${res.statusCode}${status == null ? '' : ' $status'}',
      if (message != null && message.isNotEmpty) message,
    ].join(': ');
    final clean = _sanitize(text, apiKey).replaceAll(RegExp(r'\s+'), ' ');
    return clean.length > 300 ? '${clean.substring(0, 300)}…' : clean;
  }

  static String _sanitize(String text, String apiKey) =>
      apiKey.isEmpty ? text : text.replaceAll(apiKey, '•••');
}
