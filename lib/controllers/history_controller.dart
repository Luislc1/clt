import 'package:flutter/foundation.dart';

import '../data/repositories/entry_repository.dart';
import '../models/entry.dart';

/// Um dia do histórico com seus lançamentos e o saldo do dia.
class DayGroup {
  const DayGroup(this.date, this.entries);
  final DateTime date;
  final List<Entry> entries;

  int get balanceCents => entries.fold(0, (sum, e) => sum + e.signedCents);
}

/// Categoria disponível no filtro do histórico.
class CategoryOption {
  const CategoryOption(this.id, this.name, this.icon, [this.slug]);
  final int id;
  final String name;
  final String? icon;

  /// Define a cor da categoria no filtro.
  final String? slug;
}

/// Histórico do mês: lista completa agrupada por dia, com filtro por categoria (RF-09).
class HistoryController extends ChangeNotifier {
  HistoryController(this._entries, {required this.month, this.categoryFilter});

  final EntryRepository _entries;
  final DateTime month;

  List<Entry> _all = const [];
  bool loading = true;

  /// Categoria filtrada (null = todas). Mude por [filterByCategory].
  int? categoryFilter;

  /// Categorias que têm lançamento no mês, na ordem em que aparecem.
  List<CategoryOption> get categories {
    final seen = <int>{};
    return [
      for (final e in _all)
        if (seen.add(e.categoryId))
          CategoryOption(e.categoryId, e.categoryName ?? '', e.categoryIcon, e.categorySlug),
    ];
  }

  List<Entry> get filtered =>
      categoryFilter == null ? _all : _all.where((e) => e.categoryId == categoryFilter).toList();

  /// Lançamentos agrupados por dia, do mais recente para o mais antigo.
  List<DayGroup> get groups {
    final map = <DateTime, List<Entry>>{};
    for (final e in filtered) {
      map.putIfAbsent(DateTime(e.date.year, e.date.month, e.date.day), () => []).add(e);
    }
    final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final d in days) DayGroup(d, map[d]!)];
  }

  int get filteredExpenseCents =>
      filtered.where((e) => e.signedCents < 0).fold(0, (sum, e) => sum + e.amountCents);

  int get filteredIncomeCents =>
      filtered.where((e) => e.signedCents > 0).fold(0, (sum, e) => sum + e.amountCents);

  Future<void> load() async {
    loading = true;
    notifyListeners();
    _all = await _entries.inMonth(month);
    // Se a categoria filtrada sumiu do mês (ex.: excluída), limpa o filtro.
    if (categoryFilter != null && !_all.any((e) => e.categoryId == categoryFilter)) {
      categoryFilter = null;
    }
    loading = false;
    notifyListeners();
  }

  void filterByCategory(int? categoryId) {
    categoryFilter = categoryId;
    notifyListeners();
  }

  Future<void> delete(int entryId) async {
    _all = _all.where((e) => e.id != entryId).toList();
    notifyListeners();
    await _entries.delete(entryId);
    await load();
  }
}
