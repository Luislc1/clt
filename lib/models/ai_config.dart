/// Provedor de IA que interpreta a fala. Cada um tem a sua chave (no armazenamento seguro)
/// e o seu modelo, editável em Ajustes.
enum AiProvider {
  gemini('gemini', 'Gemini', 'Google', 'gemini-3.5-flash-lite'),

  /// OpenAI ou qualquer serviço com a mesma API (OpenRouter, Groq, DeepSeek, Ollama...).
  openai('openai', 'OpenAI', 'OpenAI', 'gpt-6-luna'),
  anthropic('anthropic', 'Claude', 'Anthropic', 'claude-opus-5-5');

  const AiProvider(this.id, this.label, this.company, this.defaultModel);

  /// Valor salvo em `settings`.
  final String id;
  final String label;
  final String company;
  final String defaultModel;

  static AiProvider fromId(String? v) => values.firstWhere((p) => p.id == v, orElse: () => gemini);

  /// Endereço padrão da API compatível com OpenAI.
  static const openAiBaseUrl = 'https://api.openai.com/v1';

  /// Passos para gerar a chave, mostrados na tela "Configurar IA".
  List<String> get keySteps => switch (this) {
    gemini => const [
      'Acesse aistudio.google.com/apikey',
      'Toque em “Create API key”',
      'Copie a chave e cole aqui',
    ],
    openai => const [
      'Acesse platform.openai.com/api-keys',
      'Toque em “Create new secret key”',
      'Copie a chave e cole aqui',
    ],
    anthropic => const [
      'Acesse platform.claude.com e entre na sua conta',
      'Em “API keys”, toque em “Create key”',
      'Copie a chave e cole aqui',
    ],
  };

  String get keyHint => switch (this) {
    gemini => 'Cole a chave gerada no Google AI Studio.',
    openai => 'Cole a chave da OpenAI (ou do serviço compatível).',
    anthropic => 'Cole a chave gerada no Claude Console.',
  };

  /// Aviso de privacidade da tela da chave.
  String get privacyNote => switch (this) {
    gemini =>
      'Apenas o texto da sua fala é enviado ao Google, nunca o áudio. No plano gratuito da '
          'API, o Google pode usar o conteúdo enviado para melhorar os produtos dele.',
    openai =>
      'Apenas o texto da sua fala é enviado à OpenAI (ou ao serviço do endereço configurado), '
          'nunca o áudio.',
    anthropic => 'Apenas o texto da sua fala é enviado à Anthropic, nunca o áudio.',
  };

  /// Onde adicionar créditos, para a mensagem de créditos esgotados.
  String get billingPlace => switch (this) {
    gemini => 'no AI Studio ou use uma chave de um projeto sem cobrança (plano gratuito)',
    openai => 'na conta da OpenAI (ou do serviço configurado)',
    anthropic => 'no Claude Console (Billing)',
  };
}

/// Textos do agente editáveis em Ajustes. null = usar o padrão do app.
class PromptTemplates {
  const PromptTemplates({this.system, this.input, this.output});

  /// Instruções (sistema). Marcadores: {hoje}, {dia_semana}, {categorias}, {custos_fixos}.
  final String? system;

  /// Mensagem enviada com a fala. Marcadores: {frase}, {hoje}.
  final String? input;

  /// Formato da resposta. Marcadores: {campos}, {slugs}. Personalizado, o app deixa de
  /// impor o schema e confia no texto (os nomes dos campos precisam continuar os mesmos).
  final String? output;

  bool get isDefault => system == null && input == null && output == null;

  static const none = PromptTemplates();
}

/// Tudo o que uma chamada de IA precisa. A chave nunca vai para log nem para o SQLite.
class AiConfig {
  const AiConfig({
    required this.provider,
    required this.apiKey,
    required this.model,
    this.baseUrl,
    this.prompts = PromptTemplates.none,
  });

  final AiProvider provider;
  final String apiKey;
  final String model;

  /// Só OpenAI compatível.
  final String? baseUrl;
  final PromptTemplates prompts;

  @override
  String toString() => 'AiConfig(${provider.id}, $model)'; // sem a chave
}
