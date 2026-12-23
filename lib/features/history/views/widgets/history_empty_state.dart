import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/clt_logo.dart';

class HistoryEmptyState extends StatelessWidget {
  const HistoryEmptyState({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CltSymbol(size: 44, color: context.palette.textMuted),
        const SizedBox(height: 12),
        Text(
          'Nenhum lançamento neste mês.',
          style: context.text.bodyM.copyWith(color: context.palette.textSecondary),
        ),
      ],
    ),
  );
}
