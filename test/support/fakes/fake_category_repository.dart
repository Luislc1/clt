import 'package:clt/features/categories/data/category_repository.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry_type.dart';

import '../test_data.dart';

class FakeCategoryRepository implements CategoryRepository {
  const FakeCategoryRepository([this.categories = TestData.categories]);

  final List<EntryCategory> categories;

  @override
  Future<List<EntryCategory>> all({EntryType? kind}) async => [
    for (final category in categories)
      if (kind == null || category.kind == kind) category,
  ];
}
