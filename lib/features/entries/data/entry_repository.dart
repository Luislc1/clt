import 'package:clt/features/entries/models/entry.dart';

abstract interface class EntryRepository {
  Future<int> insert(Entry entry);

  Future<void> update(Entry entry);

  Future<void> delete(int id);

  Future<Entry?> byId(int id);

  Future<List<Entry>> inMonth(DateTime month);
}
