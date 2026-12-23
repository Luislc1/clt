enum AiProvider {
  gemini(
    id: 'gemini',
    label: 'Gemini',
    company: 'Google',
    defaultModel: 'gemini-3.5-flash-lite',
    keySteps: [
      'Acesse aistudio.google.com/apikey',
      'Toque em “Create API key”',
      'Copie a chave e cole aqui',
    ],
    keyHint: 'Cole a chave gerada no Google AI Studio.',
    privacyNote:
        'Apenas o texto da sua fala é enviado ao Google, nunca o áudio. No plano gratuito da '
        'API, o Google pode usar o conteúdo enviado para melhorar os produtos dele.',
    billingPlace: 'no AI Studio ou use uma chave de um projeto sem cobrança (plano gratuito)',
  ),
  openai(
    id: 'openai',
    label: 'OpenAI',
    company: 'OpenAI',
    defaultModel: 'gpt-6-luna',
    keySteps: [
      'Acesse platform.openai.com/api-keys',
      'Toque em “Create new secret key”',
      'Copie a chave e cole aqui',
    ],
    keyHint: 'Cole a chave da OpenAI (ou do serviço compatível).',
    privacyNote:
        'Apenas o texto da sua fala é enviado à OpenAI (ou ao serviço do endereço configurado), '
        'nunca o áudio.',
    billingPlace: 'na conta da OpenAI (ou do serviço configurado)',
    usesBaseUrl: true,
  ),
  anthropic(
    id: 'anthropic',
    label: 'Claude',
    company: 'Anthropic',
    defaultModel: 'claude-opus-5-5',
    keySteps: [
      'Acesse platform.claude.com e entre na sua conta',
      'Em “API keys”, toque em “Create key”',
      'Copie a chave e cole aqui',
    ],
    keyHint: 'Cole a chave gerada no Claude Console.',
    privacyNote: 'Apenas o texto da sua fala é enviado à Anthropic, nunca o áudio.',
    billingPlace: 'no Claude Console (Billing)',
  );

  const AiProvider({
    required this.id,
    required this.label,
    required this.company,
    required this.defaultModel,
    required this.keySteps,
    required this.keyHint,
    required this.privacyNote,
    required this.billingPlace,
    this.usesBaseUrl = false,
  });

  final String id;
  final String label;
  final String company;
  final String defaultModel;
  final List<String> keySteps;
  final String keyHint;
  final String privacyNote;
  final String billingPlace;
  final bool usesBaseUrl;

  static const openAiBaseUrl = 'https://api.openai.com/v1';

  static AiProvider fromId(String? id) =>
      values.firstWhere((p) => p.id == id, orElse: () => gemini);
}
