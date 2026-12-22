import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../widgets/glass_card.dart';
import '../widgets/clt_logo.dart';
import 'api_key_view.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _model;

  @override
  void initState() {
    super.initState();
    _model = TextEditingController(text: context.read<SettingsController>().model);
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Chave do Google AI Studio', style: context.text.h3),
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
                                .push(MaterialPageRoute(builder: (_) => const ApiKeyView())),
                        child: Text(s.hasKey ? 'Trocar chave' : 'Configurar'),
                      ),
                    ),
                    if (s.hasKey) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _confirmRemove(context, s),
                          child: const Text('Remover'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text('Modelo do Gemini', style: context.text.h3),
          const SizedBox(height: 8),
          Text(
            'Troque se o modelo for descontinuado. Veja os disponíveis no AI Studio. '
            'Padrão: ${SettingsController.defaultModel}.',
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
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Modelo salvo')));
                  }
                },
              ),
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
        title: const Text('Remover a chave?'),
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
