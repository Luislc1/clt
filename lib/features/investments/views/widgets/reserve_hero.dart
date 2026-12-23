import 'package:material_ui/material_ui.dart';

import 'package:clt/features/investments/controllers/investments_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/core/utils/labels.dart';

class ReserveHero extends StatelessWidget {
  const ReserveHero({super.key, required this.controller});
  final InvestmentsController controller;

  static const scaleMonths = InvestmentsController.goalMonths * 2;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = controller;
    final covered = c.monthsCovered;
    final reached = covered != null && covered >= InvestmentsController.goalMonths;
    final soft = p.onHero.withValues(alpha: 0.85);
    return Container(
      decoration: BoxDecoration(color: p.reserveHero, borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: HeroRings(
        color: p.onHero.withValues(alpha: 0.10),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.savings_outlined, color: soft, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Reserva de emergência',
                      style: AppText.bodyL.copyWith(color: soft, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (reached)
                    const StatusPill(
                      text: 'Meta batida',
                      icon: Icons.check_rounded,
                      background: AppColors.gold,
                      foreground: AppColors.ink,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Money.format(c.totalCents),
                  style: AppText.moneyHero.copyWith(
                    color: p.onHero,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                covered == null
                    ? 'Cadastre seus custos fixos para ver quantos meses ela cobre.'
                    : 'Cobre ${monthsLabel(covered)} dos seus custos fixos',
                style: AppText.bodyL.copyWith(
                  color: covered == null ? soft : p.onHero,
                  fontWeight: covered == null ? FontWeight.w400 : FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
              if (covered != null) ...[
                const SizedBox(height: 16),
                _GoalRuler(months: covered, color: p.onHero),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalRuler extends StatelessWidget {
  const _GoalRuler({required this.months, required this.color});
  final double months;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const scale = ReserveHero.scaleMonths;
    final value = (months / scale).clamp(0, 1).toDouble();
    final label = AppText.bodyS.copyWith(color: color.withValues(alpha: 0.85));
    return Semantics(
      label: 'Reserva: ${monthsLabel(months)} de ${InvestmentsController.goalMonths} da meta',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: 16,
            child: LayoutBuilder(
              builder: (_, box) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Container(
                    height: 10,
                    width: box.maxWidth * value,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Positioned(
                    left: box.maxWidth / 2 - 1,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 2,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('0', style: label),
              Expanded(
                child: Text(
                  '${InvestmentsController.goalMonths} meses · meta',
                  style: label,
                  textAlign: TextAlign.center,
                ),
              ),
              Text('$scale meses', style: label),
            ],
          ),
        ],
      ),
    );
  }
}
