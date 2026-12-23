import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/models/entry.dart';

class FakeEntryRepository implements EntryRepository {
  FakeEntryRepository([Iterable<Entry> entries = const []]) {
    entries.forEach(_store);
  }

  final entries = <Entry>[];
  var _nextId = 1;

  @override
  Future<int> insert(Entry entry) async => _store(entry);

  @override
  Future<void> update(Entry entry) async {
    final index = entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) entries[index] = entry;
  }

  @override
  Future<void> delete(int id) async => entries.removeWhere((e) => e.id == id);

  @override
  Future<Entry?> byId(int id) async => entries.where((e) => e.id == id).firstOrNull;

  @override
  Future<List<Entry>> inMonth(DateTime month) async {
    final ref = Dates.refMonth(month);
    return [
      for (final entry in entries)
        if (Dates.refMonth(entry.date) == ref) entry,
    ]..sort((a, b) => b.date.compareTo(a.date));
  }

  int _store(Entry entry) {
    final id = entry.id ?? _nextId++;
    entries.add(
      Entry.fromMap({
        ...entry.toMap(),
        'id': id,
        'category_name': entry.categoryName,
        'category_icon': entry.categoryIcon,
        'category_slug': entry.categorySlug,
        'total_installments': entry.totalInstallments,
      }),
    );
    return id;
  }
}
