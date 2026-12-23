import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/history/controllers/history_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/views/manual_entry_view.dart';
import 'package:clt/features/entries/views/widgets/entry_tile.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/history/views/widgets/history_filter_chip.dart';
import 'package:clt/features/history/views/widgets/history_empty_state.dart';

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
    create: (c) =>
        HistoryController(c.read(), c.read(), month: month, categoryFilter: categoryId)..load(),
    child: const _History(),
  );
}

class _History extends StatelessWidget {
  const _History();

  Future<void> _edit(BuildContext context, EntryDraft draft) async {
    final history = context.read<HistoryController>();
    if (await ManualEntryView.open(context, draft)) await history.load();
  }

  Future<void> _delete(BuildContext context, int id) async {
    await context.read<HistoryController>().delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HistoryController>();
    final p = context.palette;
    final groups = h.groups;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: 'Lançamentos de ${Dates.monthName(h.month)}'),
            Expanded(
              child: h.loading && groups.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : CustomScrollView(
                      slivers: [
                        if (h.categories.length > 1)
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height: 52,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                                children: [
                                  HistoryFilterChip(
                                    label: 'Todas',
                                    selected: h.categoryFilter == null,
                                    onTap: () => h.filterByCategory(null),
                                  ),
                                  for (final c in h.categories)
                                    HistoryFilterChip(
                                      label: c.name,
                                      icon: c.icon,
                                      slug: c.slug,
                                      selected: h.categoryFilter == c.id,
                                      onTap: () => h.filterByCategory(
                                        h.categoryFilter == c.id ? null : c.id,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            child: AppCard(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${h.filtered.length} '
                                      '${h.filtered.length == 1 ? 'lançamento' : 'lançamentos'}',
                                      style: context.text.bodyM.copyWith(color: p.textSecondary),
                                    ),
                                  ),
                                  if (h.filteredIncomeCents > 0) ...[
                                    Text(
                                      '+${Money.formatPlain(h.filteredIncomeCents)}',
                                      style: AppText.moneyM.copyWith(color: p.income),
                                    ),
                                    const SizedBox(width: 14),
                                  ],
                                  Text(
                                    '−${Money.formatPlain(h.filteredExpenseCents)}',
                                    style: AppText.moneyM.copyWith(color: p.expense),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (groups.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: HistoryEmptyState(),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                            sliver: SliverList.builder(
                              itemCount: groups.length,
                              itemBuilder: (context, i) {
                                final g = groups[i];
                                final balance = g.balanceCents;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 16),
                                    SectionLabel(
                                      Dates.dayHeader(g.date),
                                      trailing: Text(
                                        '${balance < 0 ? '−' : '+'}'
                                        '${Money.formatPlain(balance.abs())}',
                                        style: AppText.moneyS.copyWith(color: p.textMuted),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    for (final e in g.entries)
                                      EntryTile(
                                        entry: e,
                                        divider: dark,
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
            ),
          ],
        ),
      ),
    );
  }
}
