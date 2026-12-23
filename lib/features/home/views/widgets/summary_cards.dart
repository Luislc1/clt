import 'package:material_ui/material_ui.dart';

import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/investments/views/investments_view.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/home/views/home_view.dart';
import 'package:clt/core/utils/labels.dart';

class _SmallCard extends StatelessWidget {
  const _SmallCard({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.footer,
    required this.onTap,
  });

  final IconData icon;
  final CategoryTone tone;
  final String label;
  final Widget value;
  final Widget footer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon: icon, background: tone.tint, foreground: tone.icon, size: 36),
        const SizedBox(height: 12),
        Text(label, style: AppText.bodyS.copyWith(color: context.palette.textSecondary)),
        const SizedBox(height: 1),
        value,
        const Spacer(),
        const SizedBox(height: 8),
        footer,
      ],
    ),
  );
}

class FixedCostsCard extends StatelessWidget {
  const FixedCostsCard({super.key, required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = p.tone('moradia');
    final next = home.nextCharge;
    final missing = home.missingFixed.length;
    final (footer, footerColor) = missing > 0
        ? (
            missing == 1
                ? '${home.missingFixed.first.description} não lançado em '
                      '${Dates.monthName(home.month)}'
                : '$missing não lançados em ${Dates.monthName(home.month)}',
            p.alertText,
          )
        : next == null
        ? ('Nenhum ainda', p.textMuted)
        : ('Próximo: ${next.recurrence.description}, dia ${next.date.day}', tone.icon);
    return _SmallCard(
      icon: Icons.calendar_today_outlined,
      tone: tone,
      label: 'Custos fixos',
      onTap: () => HomeView.openFixedCosts(context),
      value: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            text: Money.formatPlain(home.fixedCostsCents),
            style: AppText.moneyL.copyWith(color: p.textPrimary),
            children: [
              TextSpan(
                text: '/mês',
                style: AppText.moneyS.copyWith(fontSize: 10, color: p.textMuted),
              ),
            ],
          ),
        ),
      ),
      footer: Text(
        footer,
        style: AppText.caption.copyWith(color: footerColor, fontWeight: FontWeight.w600),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class ReserveCard extends StatelessWidget {
  const ReserveCard({super.key, required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = p.tone('mercado');
    final months = home.reserveMonths;
    final progress = home.reserveProgress;
    return _SmallCard(
      icon: Icons.savings_outlined,
      tone: tone,
      label: 'Reserva',
      onTap: () => InvestmentsView.open(context),
      value: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          months == null ? Money.formatShort(home.reserveTotalCents) : monthsLabel(months),
          style: AppText.moneyL.copyWith(color: p.textPrimary),
        ),
      ),
      footer: progress == null
          ? Text(
              home.reserveTotalCents > 0 ? 'Guardado' : 'Toque para guardar',
              style: AppText.caption.copyWith(color: p.textMuted, fontWeight: FontWeight.w600),
            )
          : Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ThinProgress(
                value: progress,
                color: tone.strong,
                track: p.surfaceRaised,
                semanticsLabel: 'Meta de 6 meses da reserva',
              ),
            ),
    );
  }
}
