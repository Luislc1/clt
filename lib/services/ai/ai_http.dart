import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../models/ai_config.dart';
import 'ai_exception.dart';

/// Base das chamadas REST aos provedores: tempo limite, uma nova tentativa em erro
/// passageiro, erros em português e a chave sempre escondida (•••).
abstract class AiHttpService {
  AiHttpService({http.Client? client, this.retryDelay = const Duration(milliseconds: 800)})
    : client = client ?? http.Client();

  final http.Client client;

  /// Espera antes de repetir uma chamada que falhou com erro passageiro.
  final Duration retryDelay;

  AiProvider get provider;

  Duration get timeout => const Duration(seconds: 20);

  bool isTransient(int code) => code == 500 || code == 502 || code == 503 || code == 504;

  bool isAuthError(http.Response res) => res.statusCode == 401 || res.statusCode == 403;

  bool isBillingError(http.Response res) => res.statusCode == 402;

  Future<http.Response> send(Future<http.Response> Function() call, String apiKey) async {
    try {
      return await call().timeout(timeout);
    } on TimeoutException {
      throw AiException(
        'A IA demorou para responder. Tente de novo ou lance manualmente.',
        detail: 'Tempo esgotado (${timeout.inSeconds} s)',
      );
    } on SocketException catch (e) {
      throw AiException(
        'Sem conexão com a internet. Lance manualmente.',
        detail: sanitize(e.message, apiKey),
      );
    } on http.ClientException catch (e) {
      throw AiException(
        'Não foi possível falar com a IA. Tente de novo ou lance manualmente.',
        detail: sanitize(e.message, apiKey),
      );
    }
  }

  Future<http.Response> postWithRetry(
    Uri uri,
    Map<String, String> headers,
    String body,
    String apiKey,
  ) async {
    Future<http.Response> post() =>
        send(() => client.post(uri, headers: headers, body: body), apiKey);
    final res = await post();
    if (!isTransient(res.statusCode)) return res;
    await Future<void>.delayed(retryDelay);
    return post();
  }

  void throwIfError(http.Response res, String apiKey) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw errorFor(res, apiKey);
  }

  AiException errorFor(http.Response res, String apiKey) {
    final code = res.statusCode;
    final detail = detailOf(res, apiKey);
    if (isAuthError(res)) {
      return AiException(
        'Chave da API inválida ou sem permissão. Confira em Ajustes.',
        statusCode: code,
        isAuthError: true,
        detail: detail,
      );
    }
    if (isBillingError(res)) {
      return AiException(
        'Os créditos da sua conta da API acabaram. Adicione créditos ${provider.billingPlace}.',
        statusCode: code,
        isBillingError: true,
        detail: detail,
      );
    }
    final message = switch (code) {
      404 => 'Modelo indisponível. Troque o modelo em Ajustes.',
      429 => 'Limite de uso da API atingido. Tente mais tarde ou lance manualmente.',
      400 => 'A IA recusou o pedido. Tente de novo ou lance manualmente.',
      >= 500 => 'A IA está instável agora. Tente de novo em instantes ou lance manualmente.',
      _ => 'Não foi possível falar com a IA. Tente de novo ou lance manualmente.',
    };
    return AiException(message, statusCode: code, detail: detail);
  }

  /// Texto do corpo em minúsculas, para reconhecer erros pela mensagem.
  static String bodyLower(http.Response res) =>
      utf8.decode(res.bodyBytes, allowMalformed: true).toLowerCase();

  /// `HTTP 400 INVALID_ARGUMENT: mensagem`, sem a chave e com tamanho limitado.
  /// Entende o `error` do Google ({status, message}), da OpenAI ({type, code, message})
  /// e da Anthropic ({type, message}).
  static String detailOf(http.Response res, String apiKey) {
    String? status;
    String? message;
    try {
      final error = (jsonDecode(utf8.decode(res.bodyBytes)) as Map)['error'];
      if (error is Map) {
        final s = error['status'] ?? error['code'] ?? error['type'];
        status = s is String ? s : null;
        message = error['message'] as String?;
      } else if (error is String) {
        message = error;
      }
    } catch (_) {
      final raw = utf8.decode(res.bodyBytes, allowMalformed: true).trim();
      message = raw.isEmpty ? null : raw;
    }
    final text = [
      'HTTP ${res.statusCode}${status == null ? '' : ' $status'}',
      if (message != null && message.isNotEmpty) message,
    ].join(': ');
    final clean = sanitize(text, apiKey).replaceAll(RegExp(r'\s+'), ' ');
    return clean.length > 300 ? '${clean.substring(0, 300)}…' : clean;
  }

  static String sanitize(String text, String apiKey) =>
      apiKey.isEmpty ? text : text.replaceAll(apiKey, '•••');

  /// Decodifica o corpo de uma resposta 2xx como objeto JSON.
  static Map<String, Object?> decodeBody(http.Response res) {
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map<String, Object?>) return decoded;
    } catch (_) {}
    throw const AiException(notUnderstood, detail: 'Resposta da API não é JSON');
  }

  static const notUnderstood = 'Não entendi esse gasto. Tente falar de outro jeito.';
}
