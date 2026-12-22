import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/history_controller.dart';
import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../entry/manual_entry_view.dart';
import '../widgets/category_icon.dart';
import '../widgets/clt_logo.dart';
import '../widgets/entry_tile.dart';
import '../widgets/ui.dart';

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
    if (await ManualEntryView.open(context, draft)) await history.load();
  }

  Future<void> _delete(BuildContext context, int id) async {
    final home = context.read<HomeController>();
    await context.read<HistoryController>().delete(id);
    await home.load();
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
                                  _FilterChip(
                                    label: 'Todas',
                                    selected: h.categoryFilter == null,
                                    onTap: () => h.filterByCategory(null),
                                  ),
                                  for (final c in h.categories)
                                    _FilterChip(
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

/// Chip do filtro: no tom claro da categoria; selecionado em tinta.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.slug,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? icon;
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = slug == null && icon == null ? null : p.tone(slug);
    final fill = selected ? p.ink : (tone?.tint ?? p.surface);
    final fg = selected ? p.onInk : (tone?.icon ?? p.textPrimary);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: fill,
          shape: StadiumBorder(
            side: BorderSide(color: tone == null && !selected ? p.border : Colors.transparent),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(categoryIconData(icon), size: 16, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: AppText.bodyM.copyWith(color: fg, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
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
        Text(
          'Nenhum lançamento neste mês.',
          style: context.text.bodyM.copyWith(color: context.palette.textSecondary),
        ),
      ],
    ),
  );
}
