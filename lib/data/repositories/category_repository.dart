import 'package:sqflite/sqflite.dart';

import '../../models/category.dart';
import '../../models/enums.dart';
import '../database/app_database.dart';

class CategoryRepository {
  CategoryRepository(AppDatabase database) : _db = database.db;

  final Database _db;

  Future<List<EntryCategory>> all({EntryType? kind}) async {
    final rows = await _db.query(
      'categories',
      where: kind == null ? null : 'kind = ?',
      whereArgs: kind == null ? null : [kind.db],
      orderBy: 'is_system DESC, sort_order, name',
    );
    return rows.map(EntryCategory.fromMap).toList();
  }

  Future<EntryCategory?> bySlug(String slug) async {
    final rows = await _db.query('categories', where: 'slug = ?', whereArgs: [slug], limit: 1);
    return rows.isEmpty ? null : EntryCategory.fromMap(rows.first);
  }

  /// Cria uma categoria personalizada a partir do texto de "Outro" (RF-04).
  /// Se já existir uma com o mesmo slug, devolve a existente.
  Future<EntryCategory> createCustom(String name, EntryType kind) async {
    final slug = _slugify(name);
    final existing = await bySlug(slug);
    if (existing != null) return existing;
    final maxOrder =
        Sqflite.firstIntValue(await _db.rawQuery('SELECT MAX(sort_order) FROM categories')) ?? 0;
    final category = EntryCategory(
      slug: slug,
      name: name.trim(),
      kind: kind,
      icon: 'label',
      isSystem: false,
      sortOrder: maxOrder + 1,
    );
    final id = await _db.insert('categories', category.toMap());
    return EntryCategory(
      id: id,
      slug: category.slug,
      name: category.name,
      kind: category.kind,
      icon: category.icon,
      isSystem: false,
      sortOrder: category.sortOrder,
    );
  }

  static String _slugify(String input) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    var s = input.trim().toLowerCase();
    for (var i = 0; i < from.length; i++) {
      s = s.replaceAll(from[i], to[i]);
    }
    s = s.replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    return s.isEmpty ? 'categoria' : 'custom_$s';
  }
}
