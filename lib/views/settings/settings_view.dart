import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/backup_controller.dart';
import '../../controllers/home_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../models/ai_config.dart';
import '../../models/backup.dart';
import '../widgets/clt_logo.dart';
import '../widgets/ui.dart';
import 'api_key_view.dart';
import 'prompt_settings_view.dart';

/// Ajustes: seu nome (saudação), aparência (claro ou escuro), a IA (serviço, chave,
/// modelo e prompt) e o backup (exportar e importar).
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _name;
  late final TextEditingController _model;
  late final TextEditingController _baseUrl;
  AiProvider? _shownProvider;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsController>();
    _name = TextEditingController(text: s.userName ?? '');
    _model = TextEditingController(text: s.model);
    _baseUrl = TextEditingController(text: s.baseUrl);
  }

  @override
  void dispose() {
    _name.dispose();
    _model.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  void _saved(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _saveName(SettingsController s) async {
    await s.setUserName(_name.text);
    _name.text = s.userName ?? '';
    _saved(s.userName == null ? 'Nome removido' : 'Nome salvo');
  }

  Future<void> _export(BackupController backup) async {
    try {
      if (await backup.export()) _saved('Backup salvo');
    } on BackupException catch (e) {
      _saved(e.message);
    }
  }

  /// Escolhe o arquivo, mostra o que tem nele e só troca os dados depois do "Substituir".
  Future<void> _import(BackupController backup) async {
    final settings = context.read<SettingsController>();
    final theme = context.read<ThemeController>();
    final home = context.read<HomeController>();
    try {
      final file = await backup.pick();
      if (file == null || !mounted) return;
      if (await _confirmImport(context, file) != true || !mounted) return;
      await backup.restore(file);
    } on BackupException catch (e) {
      _saved(e.message);
      return;
    }
    // Tudo mudou: relê os ajustes, o tema e a tela inicial (que já lança os meses devidos).
    await Future.wait([settings.load(), theme.reload(), home.refresh()]);
    if (!mounted) return;
    _name.text = settings.userName ?? '';
    _model.text = settings.model;
    _baseUrl.text = settings.baseUrl;
    _saved('Backup importado');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    final theme = context.watch<ThemeController>();
    final backup = context.watch<BackupController>();
    final palette = context.palette;
    final p = s.provider;
    // Trocou de provedor: o campo mostra o modelo do novo.
    if (_shownProvider != p) {
      _shownProvider = p;
      _model.text = s.model;
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: 'Ajustes'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  const SectionLabel('Você'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _saveName(s),
                    decoration: InputDecoration(
                      labelText: 'Seu nome',
                      helperText: 'Aparece na saudação da tela inicial. Opcional.',
                      fillColor: palette.surface,
                      suffixIcon: IconButton(
                        tooltip: 'Salvar nome',
                        icon: const Icon(Icons.check_rounded),
                        onPressed: () => _saveName(s),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const SectionLabel('Aparência'),
                  const SizedBox(height: 10),
                  PillSegmented<bool>(
                    track: palette.surface,
                    options: const [(false, 'Claro'), (true, 'Escuro')],
                    selected: theme.isDark,
                    onChanged: theme.setDark,
                  ),
                  const SizedBox(height: 28),
                  const SectionLabel('Inteligência artificial'),
                  const SizedBox(height: 4),
                  Text(
                    'Quem entende o que você fala. Cada serviço usa a sua própria chave.',
                    style: context.text.bodyM.copyWith(color: palette.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  PillSegmented<AiProvider>(
                    track: palette.surface,
                    options: [for (final v in AiProvider.values) (v, v.label)],
                    selected: p,
                    onChanged: s.setProvider,
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconTile(
                              icon: Icons.key_rounded,
                              background: s.hasKey ? palette.successFill : palette.surfaceRaised,
                              foreground: s.hasKey ? palette.successText : palette.textMuted,
                              size: 38,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Chave · ${p.label}', style: context.text.h3),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.hasKey
                                        ? 'Configurada · •••• ${s.keySuffix ?? ''}'
                                        : 'Não configurada. A voz fica desativada.',
                                    style: context.text.bodyM.copyWith(
                                      color: s.hasKey ? palette.income : palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: () => Navigator.of(
                                  context,
                                ).push(MaterialPageRoute(builder: (_) => ApiKeyView(provider: p))),
                                child: Text(s.hasKey ? 'Trocar chave' : 'Configurar'),
                              ),
                            ),
                            if (s.hasKey) ...[
                              const SizedBox(width: 12),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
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
                  const SizedBox(height: 4),
                  Text(
                    'Troque se o modelo for descontinuado ou para outro mais barato. '
                    'Padrão: ${p.defaultModel}.',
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
                      style: AppText.moneyS.copyWith(color: palette.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Endereço da API',
                        helperText: 'OpenAI ou compatível (OpenRouter, Groq, DeepSeek, Ollama…)',
                        helperMaxLines: 2,
                        fillColor: palette.surface,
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
                  const SizedBox(height: 20),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                    onTap: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const PromptSettingsView())),
                    child: Row(
                      children: [
                        IconTile(
                          icon: Icons.tune_rounded,
                          background: palette.heroMini,
                          foreground: palette.accentText,
                          size: 38,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Prompt do agente', style: context.text.h3),
                              const SizedBox(height: 2),
                              Text(
                                s.prompts.isDefault ? 'Padrão do app' : 'Personalizado',
                                style: context.text.bodyM.copyWith(color: palette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: palette.textMuted),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const SectionLabel('Seus dados'),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconTile(
                              icon: Icons.inventory_2_outlined,
                              background: palette.surfaceRaised,
                              foreground: palette.textPrimary,
                              size: 38,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Backup', style: context.text.h3),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lançamentos, custos fixos, reserva, salários e ajustes '
                                    'num arquivo. A chave da IA não vai junto.',
                                    style: context.text.bodyM.copyWith(
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: backup.busy ? null : () => _export(backup),
                                icon: const Icon(Icons.upload_rounded),
                                label: const Text('Exportar'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: backup.busy ? null : () => _import(backup),
                                icon: const Icon(Icons.download_rounded),
                                label: const Text('Importar'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  const Center(child: CltLogo(height: 28)),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Dados salvos só neste aparelho',
                      style: context.text.bodyS.copyWith(color: palette.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmImport(BuildContext context, Backup backup) {
    final danger = context.palette.expense;
    return showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Substituir os dados?'),
        content: Text(
          'Backup de ${Dates.toBr(backup.exportedAt.toLocal())}: ${backup.summary}.\n\n'
          'Tudo o que está neste aparelho será trocado pelo que está no arquivo. '
          'Para guardar os dados atuais, exporte um backup antes.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Substituir', style: TextStyle(color: danger)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, SettingsController s) async {
    final danger = context.palette.expense;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remover a chave do ${s.provider.label}?'),
        content: const Text('O lançamento por voz fica desativado até você cadastrar outra.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Remover', style: TextStyle(color: danger)),
          ),
        ],
      ),
    );
    if (ok == true) await s.removeKey();
  }
}
