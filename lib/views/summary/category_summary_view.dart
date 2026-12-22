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
import '../widgets/glass_card.dart';

/// Gráfico completo por categoria do mês: todas as barras e a lista com valor e % (RF-10).
class CategorySummaryView extends StatelessWidget {
  const CategorySummaryView({super.key});

  void _openHistory(BuildContext context, HomeController home, CategoryTotal c) =>
      HistoryView.open(context, month: home.month, categoryId: c.categoryId);

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Gastos por categoria')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saídas em ${Dates.monthLabel(home.month).toLowerCase()}',
                  style: context.text.bodyS,
                ),
                const SizedBox(height: 6),
                Text(Money.format(home.expenseTotalCents), style: context.text.moneyXL),
                const SizedBox(height: 6),
                Text(
                  '${home.byCategory.length} '
                  '${home.byCategory.length == 1 ? 'categoria' : 'categorias'}',
                  style: context.text.bodyS,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (home.byCategory.isEmpty)
            Text(
              'Nenhuma saída neste mês.',
              style: context.text.bodyM.copyWith(color: context.palette.textSecondary),
              textAlign: TextAlign.center,
            )
          else ...[
            CategoryBarsCard(
              totals: home.byCategory,
              totalCents: home.expenseTotalCents,
              onOpenCategory: (c) => _openHistory(context, home, c),
            ),
            const SizedBox(height: 20),
            for (final c in home.byCategory)
              CategoryLegendRow(
                total: c,
                totalCents: home.expenseTotalCents,
                onTap: () => _openHistory(context, home, c),
              ),
          ],
        ],
      ),
    );
  }
}
