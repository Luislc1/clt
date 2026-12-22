import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/money.dart';
import '../../models/summary.dart';
import 'category_icon.dart';

/// Gráfico de gastos por categoria (RF-10): barras horizontais ordenadas, maior primeiro,
/// numa cor só. A maior fica em destaque (é a resposta para "onde mais gastei"); as outras
/// ficam recuadas. Comprimento relativo à maior barra; valor e % escritos ao lado.
///
/// Sem cor por categoria de propósito: são 14 categorias e a cor mudaria de mês para mês.
class CategoryChart extends StatelessWidget {
  const CategoryChart({
    super.key,
    required this.totals,
    required this.totalCents,
    this.otherCents = 0,
    this.otherCount = 0,
    this.onTapCategory,
    this.onTapOther,
  });

  /// Já em ordem decrescente.
  final List<CategoryTotal> totals;

  /// Total de saídas do mês (base do %).
  final int totalCents;

  /// Categorias juntadas em "Outras" (quando a lista foi cortada).
  final int otherCents;
  final int otherCount;

  final void Function(CategoryTotal)? onTapCategory;
  final VoidCallback? onTapOther;

  @override
  Widget build(BuildContext context) {
    if (totals.isEmpty) return const SizedBox.shrink();
    final max = totals.first.totalCents;
    return Column(
      children: [
        for (final (i, t) in totals.indexed)
          _BarRow(
            name: t.name,
            icon: t.icon,
            cents: t.totalCents,
            fraction: max == 0 ? 0 : t.totalCents / max,
            percent: _percent(t.totalCents),
            emphasis: i == 0,
            onTap: onTapCategory == null ? null : () => onTapCategory!(t),
          ),
        if (otherCents > 0)
          _BarRow(
            name: 'Outras ($otherCount)',
            icon: null,
            cents: otherCents,
            fraction: max == 0 ? 0 : (otherCents / max).clamp(0, 1).toDouble(),
            percent: _percent(otherCents),
            emphasis: false,
            onTap: onTapOther,
          ),
      ],
    );
  }

  String _percent(int cents) {
    if (totalCents == 0) return '0%';
    final p = cents * 100 / totalCents;
    return p > 0 && p < 1 ? '<1%' : '${p.round()}%';
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.name,
    required this.icon,
    required this.cents,
    required this.fraction,
    required this.percent,
    required this.emphasis,
    this.onTap,
  });

  final String name;
  final String? icon;
  final int cents;
  final double fraction;
  final String percent;
  final bool emphasis;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: onTap != null,
      label: '$name: ${Money.format(cents)}, $percent das saídas',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CategoryIcon(icon: icon, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: context.text.bodyM.copyWith(
                              fontWeight: emphasis ? FontWeight.w600 : FontWeight.w400,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(Money.format(cents), style: AppText.moneyS),
                        SizedBox(
                          width: 44,
                          child: Text(
                            percent,
                            textAlign: TextAlign.right,
                            style: AppText.moneyS.copyWith(color: p.textMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Barra presa à esquerda (linha de base), ponta direita arredondada.
                    LayoutBuilder(
                      builder: (_, box) => TweenAnimationBuilder<double>(
                        tween: Tween(begin: animate ? 0 : fraction, end: fraction),
                        duration: animate ? const Duration(milliseconds: 450) : Duration.zero,
                        curve: Curves.easeOutCubic,
                        builder: (_, f, _) => Container(
                          width: (box.maxWidth * f).clamp(4, box.maxWidth),
                          height: 10,
                          decoration: BoxDecoration(
                            color: emphasis ? p.chartAccent : p.chartMuted,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frase-resposta acima do gráfico: "Você mais gastou com Alimentação: 38% das saídas."
class TopCategoryHeadline extends StatelessWidget {
  const TopCategoryHeadline({super.key, required this.top, required this.totalCents});
  final CategoryTotal top;
  final int totalCents;

  @override
  Widget build(BuildContext context) {
    final pct = totalCents == 0 ? 0 : (top.totalCents * 100 / totalCents).round();
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Você mais gastou com '),
          TextSpan(
            text: top.name,
            style: TextStyle(fontWeight: FontWeight.w700, color: context.palette.textPrimary),
          ),
          TextSpan(text: ': $pct% das saídas do mês.'),
        ],
      ),
      style: context.text.bodyM.copyWith(color: context.palette.textSecondary),
    );
  }
}
