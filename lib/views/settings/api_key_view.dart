import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../models/ai_config.dart';
import '../widgets/clt_logo.dart';
import '../widgets/ui.dart';

/// Configurar IA: escolher o provedor (Gemini, OpenAI ou compatível, Claude) e colar a
/// chave dele (RF-01, RF-14). A chave é testada antes de salvar.
class ApiKeyView extends StatefulWidget {
  const ApiKeyView({super.key, this.isOnboarding = false, this.provider});

  final bool isOnboarding;

  /// Provedor já escolhido (vindo de Ajustes). Sem ele, começa no provedor atual.
  final AiProvider? provider;

  @override
  State<ApiKeyView> createState() => _ApiKeyViewState();
}

class _ApiKeyViewState extends State<ApiKeyView> {
  final _key = TextEditingController();
  late final TextEditingController _baseUrl;
  late AiProvider _provider;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsController>();
    _provider = widget.provider ?? s.provider;
    _baseUrl = TextEditingController(text: s.baseUrl);
    WidgetsBinding.instance.addPostFrameCallback((_) => s.clearError());
  }

  @override
  void dispose() {
    _key.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final settings = context.read<SettingsController>();
    final ok = await settings.saveKey(
      _key.text,
      forProvider: _provider,
      newBaseUrl: _provider == AiProvider.openai ? _baseUrl.text : null,
    );
    if (!mounted || !ok) return;
    _key.clear();
    if (!widget.isOnboarding) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Chave salva e testada. Usando ${_provider.label}.')),
      );
    }
    // No onboarding, a raiz do app troca sozinha para a tela inicial.
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final p = _provider;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(24, widget.isOnboarding ? 24 : 0, 24, 32),
          children: [
            if (widget.isOnboarding) ...[
              const Align(alignment: Alignment.centerLeft, child: CltLogo(height: 36)),
              const SizedBox(height: 40),
            ] else
              const _BackOnly(),
            Text('Configurar IA', style: context.text.title),
            const SizedBox(height: 12),
            Text(
              'O CLT usa uma IA para entender o que você fala. Escolha o serviço e use a sua '
              'própria chave.',
              style: context.text.bodyL.copyWith(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 20),
            PillSegmented<AiProvider>(
              track: context.palette.surface,
              options: [for (final v in AiProvider.values) (v, v.label)],
              selected: p,
              onChanged: (v) {
                if (s.saving) return;
                s.clearError();
                setState(() => _provider = v);
              },
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Como gerar', style: context.text.h3),
                  const SizedBox(height: 10),
                  for (final (i, step) in p.keySteps.indexed)
                    Text('${i + 1}. $step', style: context.text.bodyM),
                ],
              ),
            ),
            if (p == AiProvider.openai) ...[
              const SizedBox(height: 20),
              TextField(
                controller: _baseUrl,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Endereço da API',
                  helperText: 'Troque para usar OpenRouter, Groq, DeepSeek, Ollama…',
                  helperMaxLines: 2,
                ),
              ),
            ],
            const SizedBox(height: 20),
            TextField(
              controller: _key,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Chave da API · ${p.label}',
                errorText: s.errorMessage,
                errorMaxLines: 6,
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Mostrar chave' : 'Ocultar chave',
                  icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: s.saving ? null : _save,
              child: s.saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Salvar e testar'),
            ),
            if (widget.isOnboarding) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: s.saving ? null : s.skipOnboarding,
                child: const Text('Configurar depois (lançar só manualmente)'),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'A chave fica guardada com segurança só neste aparelho. ${p.privacyNote}',
              style: context.text.bodyS,
            ),
          ],
        ),
      ),
    );
  }
}

/// Só a seta de voltar, alinhada à esquerda, acima do título grande.
class _BackOnly extends StatelessWidget {
  const _BackOnly();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Transform.translate(
        offset: const Offset(-12, 0),
        child: IconButton(
          tooltip: 'Voltar',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
    ),
  );
}
