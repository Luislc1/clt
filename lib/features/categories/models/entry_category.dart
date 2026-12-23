import 'package:clt/features/entries/models/entry_type.dart';

class EntryCategory {
  const EntryCategory({
    this.id,
    required this.slug,
    required this.name,
    required this.kind,
    required this.icon,
    this.isSystem = true,
    this.sortOrder = 0,
  });

  static const otherExpense = 'outro';
  static const otherIncome = 'outra_receita';
  static const salary = 'salario';
  static const subscriptions = 'assinaturas';

  final int? id;
  final String slug;
  final String name;
  final EntryType kind;

  final String icon;
  final bool isSystem;
  final int sortOrder;

  bool get isOther => slug == otherExpense || slug == otherIncome;

  factory EntryCategory.fromMap(Map<String, Object?> m) => EntryCategory(
    id: m['id'] as int,
    slug: m['slug'] as String,
    name: m['name'] as String,
    kind: EntryType.fromDb(m['kind'] as String),
    icon: m['icon'] as String,
    isSystem: (m['is_system'] as int) == 1,
    sortOrder: m['sort_order'] as int,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'slug': slug,
    'name': name,
    'kind': kind.db,
    'icon': icon,
    'is_system': isSystem ? 1 : 0,
    'sort_order': sortOrder,
  };
}
