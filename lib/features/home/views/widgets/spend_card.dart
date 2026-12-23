import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/views/widgets/category_legend_row.dart';

class SpendSlice {
  const SpendSlice({required this.name, required this.cents, this.slug});

  final String name;
  final int cents;

  final String? slug;

  static List<SpendSlice> from(List<CategoryTotal> top, {int otherCents = 0, int otherCount = 0}) =>
      [
        for (final c in top) SpendSlice(name: c.name, cents: c.totalCents, slug: c.slug),
        if (otherCents > 0) SpendSlice(name: 'Outras ($otherCount)', cents: otherCents),
      ];
}

class SpendCard extends StatelessWidget {
  const SpendCard({super.key, required this.slices, required this.totalCents, this.onTap});

  final List<SpendSlice> slices;
  final int totalCents;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      onTap: onTap,
      semanticLabel: 'Para onde foi. Toque para ver todas as categorias',
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Para onde foi', style: context.text.h2)),
              Text(
                Money.format(totalCents),
                style: AppText.moneyS.copyWith(fontSize: 13, color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          StackedBar(slices: slices, totalCents: totalCents),
          const SizedBox(height: 10),
          for (final s in slices) _LegendRow(slice: s, totalCents: totalCents),
        ],
      ),
    );
  }
}

class StackedBar extends StatelessWidget {
  const StackedBar({super.key, required this.slices, required this.totalCents, this.height = 14});

  final List<SpendSlice> slices;
  final int totalCents;
  final double height;

  static const _gap = 4.0;
  static const _minWidth = 8.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) {
            final shown = slices.where((s) => s.cents > 0).toList();
            if (shown.isEmpty || totalCents <= 0) {
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: p.surfaceRaised,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              );
            }
            final free = box.maxWidth - _gap * (shown.length - 1);
            final raw = [for (final s in shown) free * s.cents / totalCents];
            final small = raw.where((w) => w < _minWidth).length;
            final bigTotal = raw.where((w) => w >= _minWidth).fold(0.0, (a, b) => a + b);
            final scale = bigTotal <= 0 ? 1.0 : (free - small * _minWidth) / bigTotal;
            final widths = [for (final w in raw) w < _minWidth ? _minWidth : w * scale];
            return Row(
              children: [
                for (var i = 0; i < shown.length; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  Container(
                    width: widths[i],
                    decoration: BoxDecoration(
                      color: shown[i].slug == null ? p.chartOther : p.categoryColor(shown[i].slug),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.slice, required this.totalCents});

  final SpendSlice slice;
  final int totalCents;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = slice.slug == null ? p.chartOther : p.categoryColor(slice.slug);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              slice.name,
              style: context.text.bodyL.copyWith(fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              percentOfTotal(slice.cents, totalCents),
              style: AppText.bodyS.copyWith(color: p.textMuted),
              textAlign: TextAlign.right,
            ),
          ),
          SizedBox(
            width: 96,
            child: Text(
              Money.formatPlain(slice.cents),
              style: AppText.moneyM.copyWith(color: p.textPrimary),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
