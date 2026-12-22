import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../history/history_view.dart';
import '../widgets/category_chart.dart';
import '../widgets/glass_card.dart';

/// Gráfico completo por categoria do mês: todas, em ordem decrescente (RF-10).
class CategorySummaryView extends StatelessWidget {
  const CategorySummaryView({super.key});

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
            TopCategoryHeadline(top: home.byCategory.first, totalCents: home.expenseTotalCents),
            const SizedBox(height: 10),
            CategoryChart(
              totals: home.byCategory,
              totalCents: home.expenseTotalCents,
              onTapCategory: (c) =>
                  HistoryView.open(context, month: home.month, categoryId: c.categoryId),
            ),
          ],
        ],
      ),
    );
  }
}
