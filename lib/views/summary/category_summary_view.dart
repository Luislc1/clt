import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/summary.dart';
import '../history/history_view.dart';
import '../widgets/category_chart.dart';
import '../widgets/spend_card.dart';
import '../widgets/ui.dart';

/// Gastos por categoria do mês: a barra empilhada, o gráfico de barras com ícones
/// e a lista com valor e % de cada categoria (RF-10).
class CategorySummaryView extends StatelessWidget {
  const CategorySummaryView({super.key});

  void _openHistory(BuildContext context, HomeController home, CategoryTotal c) =>
      HistoryView.open(context, month: home.month, categoryId: c.categoryId);

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeController>();
    final p = context.palette;
    final count = home.byCategory.length;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: 'Gastos por categoria'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saiu em ${Dates.monthName(home.month)}',
                          style: context.text.bodyL.copyWith(color: p.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            Money.format(home.expenseTotalCents),
                            style: AppText.moneyHero.copyWith(color: p.textPrimary),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$count ${count == 1 ? 'categoria' : 'categorias'}',
                          style: context.text.bodyM.copyWith(color: p.textMuted),
                        ),
                        if (home.byCategory.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          StackedBar(
                            slices: SpendSlice.from(home.byCategory),
                            totalCents: home.expenseTotalCents,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (home.byCategory.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'Nenhuma saída neste mês.',
                        style: context.text.bodyM.copyWith(color: p.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else ...[
                    CategoryBarsCard(
                      totals: home.byCategory,
                      totalCents: home.expenseTotalCents,
                      onOpenCategory: (c) => _openHistory(context, home, c),
                    ),
                    const SizedBox(height: 24),
                    const SectionLabel('Todas as categorias'),
                    const SizedBox(height: 4),
                    for (final c in home.byCategory)
                      CategoryLegendRow(
                        total: c,
                        totalCents: home.expenseTotalCents,
                        onTap: () => _openHistory(context, home, c),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
