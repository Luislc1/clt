import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/history_controller.dart';
import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../entry/confirm_entry_sheet.dart';
import '../widgets/category_icon.dart';
import '../widgets/clt_logo.dart';
import '../widgets/entry_tile.dart';

/// Histórico do mês: lista completa agrupada por dia, com filtro por categoria (RF-09).
class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.month, this.categoryId});

  final DateTime month;
  final int? categoryId;

  static Future<void> open(BuildContext context, {required DateTime month, int? categoryId}) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HistoryView(month: month, categoryId: categoryId),
        ),
      );

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => HistoryController(c.read(), month: month, categoryFilter: categoryId)..load(),
    child: const _History(),
  );
}

class _History extends StatelessWidget {
  const _History();

  Future<void> _edit(BuildContext context, EntryDraft draft) async {
    final history = context.read<HistoryController>();
    if (await ConfirmEntrySheet.show(context, draft)) await history.load();
  }

  Future<void> _delete(BuildContext context, int id) async {
    final home = context.read<HomeController>();
    await context.read<HistoryController>().delete(id);
    await home.load();
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HistoryController>();
    final groups = h.groups;

    return Scaffold(
      appBar: AppBar(title: Text('Histórico · ${Dates.monthLabel(h.month)}')),
      body: h.loading && groups.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                if (h.categories.length > 1)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 56,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: const Text('Todas'),
                              selected: h.categoryFilter == null,
                              onSelected: (_) => h.filterByCategory(null),
                            ),
                          ),
                          for (final c in h.categories)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                avatar: Icon(
                                  categoryIconData(c.icon),
                                  size: 16,
                                  color: h.categoryFilter == c.id
                                      ? context.palette.onAccent
                                      : context.palette.accentText,
                                ),
                                label: Text(c.name),
                                selected: h.categoryFilter == c.id,
                                onSelected: (sel) => h.filterByCategory(sel ? c.id : null),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${h.filtered.length} '
                            '${h.filtered.length == 1 ? 'lançamento' : 'lançamentos'}',
                            style: context.text.bodyS,
                          ),
                        ),
                        if (h.filteredIncomeCents > 0) ...[
                          MoneyText(
                            '+ ${Money.formatPlain(h.filteredIncomeCents)}',
                            isExpense: false,
                          ),
                          const SizedBox(width: 12),
                        ],
                        MoneyText(
                          '− ${Money.formatPlain(h.filteredExpenseCents)}',
                          isExpense: true,
                        ),
                      ],
                    ),
                  ),
                ),
                if (groups.isEmpty)
                  const SliverFillRemaining(hasScrollBody: false, child: _Empty())
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    sliver: SliverList.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, i) {
                        final g = groups[i];
                        final balance = g.balanceCents;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 20, bottom: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      Dates.dayHeader(g.date).toUpperCase(),
                                      style: context.text.label,
                                    ),
                                  ),
                                  Text(
                                    '${balance < 0 ? '−' : '+'} '
                                    '${Money.formatPlain(balance.abs())}',
                                    style: AppText.moneyS.copyWith(
                                      fontSize: 12,
                                      color: context.palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            for (final e in g.entries)
                              EntryTile(
                                entry: e,
                                showDate: false,
                                onTap: () => _edit(context, EntryDraft.fromEntry(e)),
                                onDelete: () => _delete(context, e.id!),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CltSymbol(size: 44, color: context.palette.textMuted),
        const SizedBox(height: 12),
        Text('Nenhum lançamento neste mês.', style: context.text.bodyS),
      ],
    ),
  );
}
