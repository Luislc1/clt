import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/assistant/controllers/ai_settings_controller.dart';
import 'package:clt/features/assistant/views/api_key_view.dart';

class ApiKeyCard extends StatelessWidget {
  const ApiKeyCard({super.key});

  Future<void> _confirmRemove(BuildContext context, AiSettingsController settings) async {
    final danger = context.palette.expense;
    final remove = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Remover a chave do ${settings.provider.label}?'),
        content: const Text('O lançamento por voz fica desativado até você cadastrar outra.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text('Remover', style: TextStyle(color: danger)),
          ),
        ],
      ),
    );
    if (remove == true) await settings.removeKey();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AiSettingsController>();
    final palette = context.palette;
    final provider = settings.provider;
    final hasKey = settings.hasKey;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: Icons.key_rounded,
                background: hasKey ? palette.successFill : palette.surfaceRaised,
                foreground: hasKey ? palette.successText : palette.textMuted,
                size: 38,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Chave · ${provider.label}', style: context.text.h3),
                    const SizedBox(height: 2),
                    Text(
                      hasKey
                          ? 'Configurada · •••• ${settings.keySuffix ?? ''}'
                          : 'Não configurada. A voz fica desativada.',
                      style: context.text.bodyM.copyWith(
                        color: hasKey ? palette.income : palette.textSecondary,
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
                  onPressed: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => ApiKeyView(provider: provider))),
                  child: Text(hasKey ? 'Trocar chave' : 'Configurar'),
                ),
              ),
              if (hasKey) ...[
                const SizedBox(width: 12),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: () => _confirmRemove(context, settings),
                  child: const Text('Remover'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
