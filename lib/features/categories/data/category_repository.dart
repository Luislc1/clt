import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry_type.dart';

abstract interface class CategoryRepository {
  Future<List<EntryCategory>> all({EntryType? kind});
}
