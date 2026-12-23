import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/app_message.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/assistant/controllers/ai_settings_controller.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/views/widgets/api_key_card.dart';
import 'package:clt/features/assistant/views/widgets/prompt_card.dart';

class AiSettingsSection extends StatefulWidget {
  const AiSettingsSection({super.key});

  @override
  State<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends State<AiSettingsSection> {
  final _model = TextEditingController();
  final _baseUrl = TextEditingController();
  String? _syncedModel;
  String? _syncedBaseUrl;

  @override
  void dispose() {
    _model.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  void _sync(AiSettingsController settings) {
    final model = '${settings.provider.id}:${settings.model}';
    if (model != _syncedModel) {
      _syncedModel = model;
      _model.text = settings.model;
    }
    if (settings.baseUrl != _syncedBaseUrl) {
      _syncedBaseUrl = settings.baseUrl;
      _baseUrl.text = settings.baseUrl;
    }
  }

  Future<void> _saveModel(AiSettingsController settings) async {
    await settings.setModel(_model.text);
    _model.text = settings.model;
    if (mounted) showAppMessage(context, 'Modelo salvo');
  }

  Future<void> _saveBaseUrl(AiSettingsController settings) async {
    await settings.setBaseUrl(_baseUrl.text);
    _baseUrl.text = settings.baseUrl;
    if (mounted) showAppMessage(context, 'Endereço salvo');
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AiSettingsController>();
    final palette = context.palette;
    final provider = settings.provider;
    _sync(settings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Inteligência artificial'),
        const SizedBox(height: 4),
        Text(
          'Quem entende o que você fala. Cada serviço usa a sua própria chave.',
          style: context.text.bodyM.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        PillSegmented<AiProvider>(
          track: palette.surface,
          options: [for (final p in AiProvider.values) (p, p.label)],
          selected: provider,
          onChanged: settings.setProvider,
        ),
        const SizedBox(height: 12),
        const ApiKeyCard(),
        const SizedBox(height: 24),
        Text('Modelo', style: context.text.h3),
        const SizedBox(height: 4),
        Text(
          'Troque se o modelo for descontinuado ou para outro mais barato. '
          'Padrão: ${provider.defaultModel}.',
          style: context.text.bodyM.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _model,
          autocorrect: false,
          style: AppText.moneyS.copyWith(color: palette.textPrimary),
          decoration: InputDecoration(
            labelText: 'Nome do modelo',
            fillColor: palette.surface,
            suffixIcon: IconButton(
              tooltip: 'Salvar modelo',
              icon: const Icon(Icons.check_rounded),
              onPressed: () => _saveModel(settings),
            ),
          ),
        ),
        if (provider.usesBaseUrl) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _baseUrl,
            autocorrect: false,
            keyboardType: TextInputType.url,
            style: AppText.moneyS.copyWith(color: palette.textPrimary),
            decoration: InputDecoration(
              labelText: 'Endereço da API',
              helperText: 'OpenAI ou compatível (OpenRouter, Groq, DeepSeek, Ollama…)',
              helperMaxLines: 2,
              fillColor: palette.surface,
              suffixIcon: IconButton(
                tooltip: 'Salvar endereço',
                icon: const Icon(Icons.check_rounded),
                onPressed: () => _saveBaseUrl(settings),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const PromptCard(),
      ],
    );
  }
}
