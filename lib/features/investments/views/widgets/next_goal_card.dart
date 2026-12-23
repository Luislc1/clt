import 'package:material_ui/material_ui.dart';

import 'package:clt/features/investments/controllers/investments_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/core/widgets/ui.dart';

class NextGoal {
  const NextGoal(this.months, this.goalCents, this.missingCents);
  final int months;
  final int goalCents;
  final int missingCents;

  static NextGoal? of(InvestmentsController c) {
    if (c.fixedCostsCents <= 0) return null;
    for (final months in const [
      InvestmentsController.goalMonths,
      InvestmentsController.goalMonths * 2,
    ]) {
      final goal = c.fixedCostsCents * months;
      if (c.totalCents < goal) return NextGoal(months, goal, goal - c.totalCents);
    }
    return null;
  }
}

class NextGoalCard extends StatelessWidget {
  const NextGoalCard({super.key, required this.goal});
  final NextGoal goal;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconTile(
            icon: Icons.adjust_rounded,
            background: p.heroMini,
            foreground: p.accentText,
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Próxima meta', style: context.text.bodyS),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      style: context.text.bodyL.copyWith(fontWeight: FontWeight.w700),
                      children: [
                        TextSpan(text: '${goal.months} meses · '),
                        TextSpan(
                          text: Money.format(goal.goalCents),
                          style: AppText.moneyM.copyWith(color: p.textPrimary, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Faltam ${Money.format(goal.missingCents)}',
                  style: context.text.bodyS.copyWith(
                    color: p.accentText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
