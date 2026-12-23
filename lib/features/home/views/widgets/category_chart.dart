import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/features/home/views/widgets/chart_art.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/views/widgets/category_legend_row.dart';

class _Bar {
  const _Bar({required this.name, required this.icon, required this.cents, this.category});

  final String name;
  final String? icon;
  final int cents;

  final CategoryTotal? category;
}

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

  final List<CategoryTotal> totals;

  final int totalCents;

  final int otherCents;
  final int otherCount;

  final void Function(CategoryTotal)? onOpenCategory;
  final VoidCallback? onOpenOther;
  final double artHeight;

  @override
  State<CategoryBarsCard> createState() => _CategoryBarsCardState();
}

class _CategoryBarsCardState extends State<CategoryBarsCard> {
  int? _selectedId;
  static const _otherId = -1;

  bool _grown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _grown = true);
    });
  }

  int _idOf(_Bar b) => b.category?.categoryId ?? _otherId;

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
    final floor = maxCents * 0.03;

    Color colorOf(int i) {
      final base = barColor(p, bars[i].category?.slug, other: bars[i].category == null);
      return selected == null || selected == i ? base : base.withValues(alpha: 0.28);
    }

    return LayoutBuilder(
      builder: (context, box) {
        final n = bars.length;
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
