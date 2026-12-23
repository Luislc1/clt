import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/widgets/clt_logo.dart';
import 'package:clt/core/widgets/ui.dart';

class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key, required this.month});
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DashedBox(
        child: Row(
          children: [
            CltSymbol(size: 40, color: p.textMuted),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nada lançado em ${Dates.monthName(month)}',
                    style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Segure o microfone e fale: “gastei 45 no posto”.',
                    style: context.text.bodyM.copyWith(color: p.textSecondary),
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
