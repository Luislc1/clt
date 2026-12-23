import 'package:flutter/foundation.dart';

import 'package:clt/core/events/data_changes.dart';
import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/models/day_group.dart';
import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/history/models/category_option.dart';

class HistoryController extends ChangeNotifier {
  HistoryController(this._entries, this._changes, {required this.month, this.categoryFilter});

  final EntryRepository _entries;
  final DataChangeNotifier _changes;
  final DateTime month;

  List<Entry> _all = const [];
  bool loading = true;
  int? categoryFilter;

  List<CategoryOption> get categories {
    final seen = <int>{};
    return [
      for (final entry in _all)
        if (seen.add(entry.categoryId))
          CategoryOption(
            entry.categoryId,
            entry.categoryName ?? '',
            entry.categoryIcon,
            entry.categorySlug,
          ),
    ];
  }

  List<Entry> get filtered =>
      categoryFilter == null ? _all : _all.where((e) => e.categoryId == categoryFilter).toList();

  List<DayGroup> get groups => DayGroup.group(filtered, newestFirst: true);

  int get filteredExpenseCents =>
      filtered.where((e) => e.signedCents < 0).fold(0, (sum, e) => sum + e.amountCents);

  int get filteredIncomeCents =>
      filtered.where((e) => e.signedCents > 0).fold(0, (sum, e) => sum + e.amountCents);

  Future<void> load() async {
    loading = true;
    notifyListeners();
    _all = await _entries.inMonth(month);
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
    _changes.dataChanged();
    await load();
  }
}
