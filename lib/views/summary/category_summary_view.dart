import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../history/history_view.dart';
import '../widgets/category_bar.dart';
import '../widgets/glass_card.dart';

/// Resumo por categoria do mês: ordem decrescente, barra proporcional e percentual (RF-10).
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
          for (final c in home.byCategory)
            CategoryBar(
              total: c,
              percent: home.percentOf(c),
              onTap: () => HistoryView.open(context, month: home.month, categoryId: c.categoryId),
            ),
        ],
      ),
    );
  }
}
