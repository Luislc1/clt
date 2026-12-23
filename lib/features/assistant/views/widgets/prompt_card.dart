import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/assistant/controllers/prompt_controller.dart';
import 'package:clt/features/assistant/views/prompt_settings_view.dart';

class PromptCard extends StatelessWidget {
  const PromptCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDefault = context.select<PromptController, bool>((c) => c.prompts.isDefault);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PromptSettingsView())),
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
                  isDefault ? 'Padrão do app' : 'Personalizado',
                  style: context.text.bodyM.copyWith(color: palette.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: palette.textMuted),
        ],
      ),
    );
  }
}
