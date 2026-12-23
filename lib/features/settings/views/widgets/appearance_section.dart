import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/settings/controllers/theme_controller.dart';

class AppearanceSection extends StatelessWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Aparência'),
        const SizedBox(height: 10),
        PillSegmented<bool>(
          track: context.palette.surface,
          options: const [(false, 'Claro'), (true, 'Escuro')],
          selected: theme.isDark,
          onChanged: theme.setDark,
        ),
      ],
    );
  }
}
