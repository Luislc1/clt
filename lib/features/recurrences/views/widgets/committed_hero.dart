import 'package:material_ui/material_ui.dart';

import 'package:clt/features/recurrences/controllers/recurrences_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/core/widgets/ui.dart';

class CommittedHero extends StatelessWidget {
  const CommittedHero({super.key, required this.controller, required this.monthIncomeCents});
  final RecurrencesController controller;
  final int monthIncomeCents;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = controller.monthlyTotalCents;
    final count = controller.items.length;
    final income = monthIncomeCents;
    final parts = [
      if (income > 0 && total > 0)
        '${(total * 100 / income).round()}% do que entrou em ${Dates.monthName(Dates.today())}',
      '$count ${count == 1 ? 'cobrança' : 'cobranças'}',
    ];
    return Container(
      decoration: BoxDecoration(color: p.fixedHero, borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: HeroRings(
        color: p.onHero.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Comprometido por mês',
                style: AppText.bodyL.copyWith(
                  color: p.onHero.withValues(alpha: 0.85),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Money.format(total),
                  style: AppText.moneyHero.copyWith(
                    color: p.onHero,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                parts.join(' · '),
                style: AppText.bodyM.copyWith(color: p.onHero.withValues(alpha: 0.85)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
