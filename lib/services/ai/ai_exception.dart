/// Erro com mensagem pronta para o usuário (docs/ARQUITETURA.md §6). Nunca contém a chave.
class AiException implements Exception {
  const AiException(
    this.userMessage, {
    this.statusCode,
    this.isAuthError = false,
    this.isBillingError = false,
    this.detail,
  });

  final String userMessage;
  final int? statusCode;

  /// Chave inválida ou sem permissão: a View deve levar o usuário à tela da chave.
  final bool isAuthError;

  /// Créditos da conta da API esgotados.
  final bool isBillingError;

  /// Detalhe técnico para diagnóstico (código HTTP e mensagem do provedor), sem a chave.
  final String? detail;

  /// O usuário precisa trocar a chave (ou a conta dela): chave inválida ou sem créditos.
  bool get needsNewKey => isAuthError || isBillingError;

  @override
  String toString() => 'AiException($statusCode): $userMessage';
}
