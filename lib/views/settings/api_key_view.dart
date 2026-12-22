import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../widgets/glass_card.dart';
import '../widgets/clt_logo.dart';

/// Configurar IA: chave do Google AI Studio (RF-01).
class ApiKeyView extends StatefulWidget {
  const ApiKeyView({super.key, this.isOnboarding = false});

  final bool isOnboarding;

  @override
  State<ApiKeyView> createState() => _ApiKeyViewState();
}

class _ApiKeyViewState extends State<ApiKeyView> {
  final _key = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final settings = context.read<SettingsController>();
    final ok = await settings.saveKey(_key.text);
    if (!mounted || !ok) return;
    _key.clear();
    if (!widget.isOnboarding) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('Chave salva e testada')));
    }
    // No onboarding, a raiz do app troca sozinha para a tela inicial.
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    return Scaffold(
      appBar: widget.isOnboarding ? null : AppBar(title: const Text('Chave da API')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            if (widget.isOnboarding) ...[
              const Align(alignment: Alignment.centerLeft, child: CltLogo(height: 36)),
              const SizedBox(height: 40),
            ],
            Text('Configurar IA', style: context.text.h1),
            const SizedBox(height: 12),
            Text(
              'O CLT usa o Gemini para entender o que você fala. '
              'Use a sua própria chave do Google AI Studio.',
              style: context.text.bodyL.copyWith(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 24),
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Como gerar', style: context.text.h3),
                  const SizedBox(height: 10),
                  Text('1. Acesse aistudio.google.com/apikey', style: context.text.bodyM),
                  Text('2. Toque em “Create API key”', style: context.text.bodyM),
                  Text('3. Copie a chave e cole aqui', style: context.text.bodyM),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _key,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Chave da API',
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
              'A chave fica guardada com segurança só neste aparelho. '
              'Apenas o texto da sua fala é enviado ao Google, nunca o áudio. '
              'No plano gratuito da API, o Google pode usar o conteúdo enviado para melhorar os produtos dele.',
              style: context.text.bodyS,
            ),
          ],
        ),
      ),
    );
  }
}
