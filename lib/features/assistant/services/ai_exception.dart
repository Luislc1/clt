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

  final bool isAuthError;

  final bool isBillingError;

  final String? detail;

  bool get needsNewKey => isAuthError || isBillingError;

  @override
  String toString() => 'AiException($statusCode): $userMessage';
}
