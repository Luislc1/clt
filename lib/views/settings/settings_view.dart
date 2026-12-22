import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../widgets/glass_card.dart';
import '../widgets/clt_logo.dart';
import '../../models/ai_config.dart';
import 'api_key_view.dart';
import 'prompt_settings_view.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _model;
  late final TextEditingController _baseUrl;
  AiProvider? _shownProvider;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsController>();
    _model = TextEditingController(text: s.model);
    _baseUrl = TextEditingController(text: s.baseUrl);
  }

  @override
  void dispose() {
    _model.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  void _saved(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final p = s.provider;
    // Trocou de provedor: o campo mostra o modelo do novo.
    if (_shownProvider != p) {
      _shownProvider = p;
      _model.text = s.model;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Inteligência artificial', style: context.text.h3),
          const SizedBox(height: 4),
          Text(
            'Quem entende o que você fala. Cada serviço usa a sua própria chave.',
            style: context.text.bodyS,
          ),
          const SizedBox(height: 12),
          SegmentedButton<AiProvider>(
            segments: [
              for (final v in AiProvider.values)
                ButtonSegment(
                  value: v,
                  label: Text(v.label),
                  icon: s.hasKeyFor(v) ? const Icon(Icons.key_rounded, size: 16) : null,
                ),
            ],
            selected: {p},
            onSelectionChanged: (sel) => s.setProvider(sel.first),
            showSelectedIcon: false,
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Chave · ${p.label}', style: context.text.h3),
                const SizedBox(height: 8),
                Text(
                  s.hasKey
                      ? 'Configurada · •••• ${s.keySuffix ?? ''}'
                      : 'Não configurada. O lançamento por voz fica desativado.',
                  style: context.text.bodyM.copyWith(
                    color: s.hasKey ? context.palette.income : context.palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () =>
                            Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => ApiKeyView(provider: p))),
                        child: Text(s.hasKey ? 'Trocar chave' : 'Configurar'),
                      ),
                    ),
                    if (s.hasKey) ...[
                      const SizedBox(width: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                        onPressed: () => _confirmRemove(context, s),
                        child: const Text('Remover'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Modelo', style: context.text.h3),
          const SizedBox(height: 8),
          Text(
            'Troque se o modelo for descontinuado ou para outro mais barato. '
            'Padrão: ${p.defaultModel}.',
            style: context.text.bodyS,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _model,
            autocorrect: false,
            style: AppText.moneyS.copyWith(color: context.palette.textPrimary),
            decoration: InputDecoration(
              labelText: 'Nome do modelo',
              suffixIcon: IconButton(
                tooltip: 'Salvar modelo',
                icon: const Icon(Icons.check_rounded),
                onPressed: () async {
                  await s.setModel(_model.text);
                  _model.text = s.model;
                  _saved('Modelo salvo');
                },
              ),
            ),
          ),
          if (p == AiProvider.openai) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _baseUrl,
              autocorrect: false,
              keyboardType: TextInputType.url,
              style: AppText.moneyS.copyWith(color: context.palette.textPrimary),
              decoration: InputDecoration(
                labelText: 'Endereço da API',
                helperText: 'OpenAI ou compatível (OpenRouter, Groq, DeepSeek, Ollama…)',
                helperMaxLines: 2,
                suffixIcon: IconButton(
                  tooltip: 'Salvar endereço',
                  icon: const Icon(Icons.check_rounded),
                  onPressed: () async {
                    await s.setBaseUrl(_baseUrl.text);
                    _baseUrl.text = s.baseUrl;
                    _saved('Endereço salvo');
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Material(
            color: context.palette.surfaceRaised,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Icon(Icons.tune_rounded, color: context.palette.accentText),
              title: Text(
                'Prompt do agente',
                style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                s.prompts.isDefault ? 'Padrão do app' : 'Personalizado',
                style: context.text.bodyS,
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: context.palette.textMuted),
              onTap: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const PromptSettingsView())),
            ),
          ),
          const SizedBox(height: 40),
          const Center(child: CltLogo(height: 28)),
          const SizedBox(height: 8),
          Center(child: Text('Dados salvos só neste aparelho', style: context.text.bodyS)),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, SettingsController s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remover a chave do ${s.provider.label}?'),
        content: const Text('O lançamento por voz fica desativado até você cadastrar outra.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Remover', style: TextStyle(color: context.palette.expense)),
          ),
        ],
      ),
    );
    if (ok == true) await s.removeKey();
  }
}
