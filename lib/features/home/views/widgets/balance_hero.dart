import 'package:material_ui/material_ui.dart';

import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/history/views/history_view.dart';
import 'package:clt/features/investments/views/investments_view.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/home/views/widgets/salary_sheet.dart';

class BalanceHero extends StatelessWidget {
  const BalanceHero({super.key, required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = home.summary;
    final balance = s.balanceCents;
    final monthName = Dates.monthName(home.month);
    final comparison = home.expenseComparison;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final Widget? pill = s.salaryCents == null && home.isCurrentMonth
        ? _HeroPill(
            icon: Icons.add_rounded,
            text: 'Informar salário de $monthName',
            onTap: () => SalarySheet.show(context),
          )
        : comparison == null
        ? null
        : _HeroPill(
            icon: comparison.less ? Icons.trending_down_rounded : Icons.trending_up_rounded,
            text:
                'Você gastou ${comparison.percent}% ${comparison.less ? 'menos' : 'mais'} '
                'que em ${Dates.monthName(Dates.addMonths(home.month, -1))}',
          );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.heroTop, p.heroBottom],
        ),
        border: dark ? Border.all(color: p.heroMiniBorder) : null,
        boxShadow: [
          BoxShadow(
            color: dark ? Colors.black : AppColors.gold.withValues(alpha: 0.32),
            blurRadius: 30,
            spreadRadius: -6,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: HeroRings(
        color: p.heroRing,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                balance < 0 ? 'Faltou em $monthName' : 'Sobrou em $monthName',
                style: AppText.bodyL.copyWith(
                  fontSize: 14,
                  color: p.heroLabel,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${balance < 0 ? '−' : ''}${Money.format(balance.abs())}',
                  style: AppText.moneyHero.copyWith(color: p.heroText),
                ),
              ),
              if (pill != null) ...[const SizedBox(height: 10), pill],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Entrou',
                      value: '+${Money.formatShort(home.incomeTotalCents)}',
                      color: p.income,
                      onTap: () => SalarySheet.show(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Saiu',
                      value: '−${Money.formatShort(s.expenseCents)}',
                      color: p.expense,
                      onTap: () => HistoryView.open(context, month: home.month),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Guardou',
                      value: Money.formatShort(s.reserveCents.abs()),
                      color: p.heroText,
                      onTap: () => InvestmentsView.open(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: onTap != null,
      child: Material(
        color: p.heroPill,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: p.heroLabel),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    text,
                    style: AppText.bodyS.copyWith(
                      color: p.heroLabel,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.heroMini,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.heroMiniBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption.copyWith(color: p.textSecondary)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: AppText.moneyM.copyWith(fontSize: 13, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
