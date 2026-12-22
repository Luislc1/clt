import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/money.dart';
import '../../models/summary.dart';
import 'category_icon.dart';
import 'chart_art.dart';

/// Uma barra do gráfico: uma categoria ou "Outras".
class _Bar {
  const _Bar({required this.name, required this.icon, required this.cents, this.category});

  final String name;
  final String? icon;
  final int cents;

  /// Nulo em "Outras".
  final CategoryTotal? category;
}

/// Percentual das saídas, sem casas: "38%", ou "<1%" para fatias muito pequenas.
String percentOfTotal(int cents, int totalCents) {
  if (totalCents <= 0) return '0%';
  final p = cents * 100 / totalCents;
  return p > 0 && p < 1 ? '<1%' : '${p.round()}%';
}

/// Gráfico de gastos por categoria (RF-10): barras verticais coloridas sobre a arte,
/// com o ícone da categoria embaixo e a legenda no rodapé do cartão.
///
/// A cor é fixa por família de categoria ([AppPalette.categoryColor]); quem identifica a
/// categoria é o ícone e a legenda, nunca só a cor. Tocar numa barra (ou no ícone) mostra
/// aquela categoria no rodapé e esmaece as outras; tocar de novo volta ao "mais gastou".
class CategoryBarsCard extends StatefulWidget {
  const CategoryBarsCard({
    super.key,
    required this.totals,
    required this.totalCents,
    this.otherCents = 0,
    this.otherCount = 0,
    this.onOpenCategory,
    this.onOpenOther,
    this.artHeight = 216,
  });

  /// Já em ordem decrescente.
  final List<CategoryTotal> totals;

  /// Total de saídas do mês (base do %).
  final int totalCents;

  /// Categorias juntadas em "Outras" (quando a lista foi cortada).
  final int otherCents;
  final int otherCount;

  final void Function(CategoryTotal)? onOpenCategory;
  final VoidCallback? onOpenOther;
  final double artHeight;

  @override
  State<CategoryBarsCard> createState() => _CategoryBarsCardState();
}

class _CategoryBarsCardState extends State<CategoryBarsCard> {
  /// Categoria tocada (id; [_otherId] para "Outras"). Pelo id, e não pela posição, para
  /// a seleção não pular para outra categoria quando o mês ou os valores mudam.
  int? _selectedId;
  static const _otherId = -1;

  /// Começa em zero e cresce no primeiro quadro (o fl_chart anima a mudança).
  bool _grown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _grown = true);
    });
  }

  int _idOf(_Bar b) => b.category?.categoryId ?? _otherId;

  /// Posição da categoria tocada nas barras atuais; nula se ela saiu do gráfico.
  int? _selectedIndex(List<_Bar> bars) {
    if (_selectedId == null) return null;
    final i = bars.indexWhere((b) => _idOf(b) == _selectedId);
    return i < 0 ? null : i;
  }

  List<_Bar> get _bars => [
    for (final t in widget.totals)
      _Bar(name: t.name, icon: t.icon, cents: t.totalCents, category: t),
    if (widget.otherCents > 0)
      _Bar(name: 'Outras (${widget.otherCount})', icon: null, cents: widget.otherCents),
  ];

  void _select(List<_Bar> bars, int i) {
    final id = _idOf(bars[i]);
    setState(() => _selectedId = _selectedId == id ? null : id);
  }

  void _open(_Bar bar) {
    final c = bar.category;
    if (c == null) {
      widget.onOpenOther?.call();
    } else {
      widget.onOpenCategory?.call(c);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bars = _bars;
    if (bars.isEmpty) return const SizedBox.shrink();
    final p = context.palette;
    final selected = _selectedIndex(bars);
    final shown = selected == null ? bars.first : bars[selected];
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: widget.artHeight,
            child: ChartArt(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 26, 14, 10),
                child: _Bars(
                  bars: bars,
                  totalCents: widget.totalCents,
                  selected: selected,
                  grown: _grown,
                  onSelect: (i) => _select(bars, i),
                ),
              ),
            ),
          ),
          _Caption(
            bar: shown,
            isTop: selected == null,
            color: barColor(p, shown.category?.slug, other: shown.category == null),
            percent: percentOfTotal(shown.cents, widget.totalCents),
            onTap: (shown.category == null ? widget.onOpenOther : widget.onOpenCategory) == null
                ? null
                : () => _open(shown),
          ),
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({
    required this.bars,
    required this.totalCents,
    required this.selected,
    required this.grown,
    required this.onSelect,
  });

  final List<_Bar> bars;
  final int totalCents;
  final int? selected;
  final bool grown;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final maxCents = bars.map((b) => b.cents).reduce(math.max).toDouble();
    // Barra mínima visível: 3% da maior, para uma categoria pequena não sumir.
    final floor = maxCents * 0.03;

    Color colorOf(int i) {
      final base = barColor(p, bars[i].category?.slug, other: bars[i].category == null);
      return selected == null || selected == i ? base : base.withValues(alpha: 0.28);
    }

    return LayoutBuilder(
      builder: (context, box) {
        final n = bars.length;
        // Cada barra ocupa uma faixa; com poucas categorias as faixas não esticam.
        final slot = math.min(box.maxWidth / n, 46.0);
        final barWidth = (slot * 0.62).clamp(10.0, 30.0);
        final iconSize = (slot * 0.66).clamp(16.0, 24.0);

        return Semantics(
          label:
              'Gastos por categoria: '
              '${[for (final b in bars) '${b.name}, ${Money.format(b.cents)}, ${percentOfTotal(b.cents, totalCents)}'].join('; ')}',
          child: BarChart(
            duration: animate ? const Duration(milliseconds: 550) : Duration.zero,
            curve: Curves.easeOutCubic,
            BarChartData(
              minY: 0,
              maxY: maxCents,
              alignment: BarChartAlignment.center,
              groupsSpace: slot - barWidth,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                topTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: iconSize + 14,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= n) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        space: 10,
                        child: Semantics(
                          button: true,
                          selected: selected == i,
                          label: bars[i].name,
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelect(i),
                            child: SizedBox(
                              width: slot,
                              child: Icon(
                                categoryIconData(bars[i].icon),
                                size: iconSize,
                                color: colorOf(i),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                handleBuiltInTouches: false,
                // A coluna inteira (até o topo) conta como toque na barra.
                allowTouchBarBackDraw: true,
                touchExtraThreshold: EdgeInsets.symmetric(horizontal: (slot - barWidth) / 2),
                touchCallback: (event, response) {
                  if (event is! FlTapUpEvent) return;
                  final i = response?.spot?.touchedBarGroupIndex;
                  if (i != null) onSelect(i);
                },
              ),
              barGroups: [
                for (var i = 0; i < n; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: grown ? math.max(bars[i].cents.toDouble(), floor) : 0,
                        width: barWidth,
                        color: colorOf(i),
                        borderRadius: BorderRadius.circular(barWidth * 0.34),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxCents,
                          color: const Color(0x00000000),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Rodapé do cartão: "Você mais gastou com Alimentação" ou a categoria tocada.
class _Caption extends StatelessWidget {
  const _Caption({
    required this.bar,
    required this.isTop,
    required this.color,
    required this.percent,
    this.onTap,
  });

  final _Bar bar;
  final bool isTop;
  final Color color;
  final String percent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: onTap != null,
      liveRegion: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 18),
          child: Row(
            children: [
              bar.category == null
                  ? CategoryBadge(icon: bar.icon, color: color)
                  : CategoryIcon(icon: bar.icon, slug: bar.category!.slug, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTop ? 'Você mais gastou com ${bar.name}' : bar.name,
                      style: context.text.bodyL.copyWith(
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${Money.format(bar.cents)} · $percent das saídas',
                      style: context.text.bodyS,
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cor da barra: a da categoria (fixa), ou cinza na barra "Outras".
Color barColor(AppPalette p, String? slug, {bool other = false}) =>
    other ? p.chartOther : p.categoryColor(slug);

/// Ícone sobre um fundo da mesma cor bem clarinho (barra "Outras", em cinza).
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.icon, required this.color, this.size = 40});

  final String? icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    alignment: Alignment.center,
    child: Icon(categoryIconData(icon), size: size * 0.52, color: color),
  );
}

/// Linha da lista completa (tela "Gastos por categoria"): a tabela por trás do gráfico.
class CategoryLegendRow extends StatelessWidget {
  const CategoryLegendRow({super.key, required this.total, required this.totalCents, this.onTap});

  final CategoryTotal total;
  final int totalCents;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final percent = percentOfTotal(total.totalCents, totalCents);
    return Semantics(
      button: onTap != null,
      label: '${total.name}: ${Money.format(total.totalCents)}, $percent das saídas',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              CategoryIcon(icon: total.icon, slug: total.slug, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(total.name, style: context.text.bodyM, overflow: TextOverflow.ellipsis),
              ),
              Text(Money.format(total.totalCents), style: AppText.moneyS),
              SizedBox(
                width: 48,
                child: Text(
                  percent,
                  textAlign: TextAlign.right,
                  style: AppText.moneyS.copyWith(color: p.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
