import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/clt_logo.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/assistant/controllers/ai_settings_controller.dart';
import 'package:clt/features/assistant/controllers/prompt_controller.dart';
import 'package:clt/features/assistant/views/widgets/ai_settings_section.dart';
import 'package:clt/features/backup/views/backup_section.dart';
import 'package:clt/features/settings/controllers/profile_controller.dart';
import 'package:clt/features/settings/controllers/theme_controller.dart';
import 'package:clt/features/settings/views/widgets/appearance_section.dart';
import 'package:clt/features/settings/views/widgets/profile_section.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  Future<void> _reload(BuildContext context) => Future.wait([
    context.read<AiSettingsController>().load(),
    context.read<PromptController>().load(),
    context.read<ProfileController>().load(),
    context.read<ThemeController>().reload(),
  ]);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
                  const ProfileSection(),
                  const SizedBox(height: 28),
                  const AppearanceSection(),
                  const SizedBox(height: 28),
                  const AiSettingsSection(),
                  const SizedBox(height: 28),
                  BackupSection(onImported: () => _reload(context)),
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
}
