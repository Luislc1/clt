import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/database_seeder.dart';

class CategorySeeder implements DatabaseSeeder {
  const CategorySeeder();

  static const List<(String, String, String, String)> defaults = [
    ('alimentacao', 'Alimentação', 'expense', 'restaurant'),
    ('mercado', 'Mercado', 'expense', 'shopping_cart'),
    ('transporte', 'Transporte', 'expense', 'directions_car'),
    ('moradia', 'Moradia', 'expense', 'home'),
    ('contas_casa', 'Contas da casa', 'expense', 'receipt_long'),
    ('saude', 'Saúde', 'expense', 'favorite'),
    ('educacao', 'Educação', 'expense', 'school'),
    ('lazer', 'Lazer', 'expense', 'celebration'),
    ('compras_online', 'Compras online', 'expense', 'shopping_bag'),
    ('assinaturas', 'Assinaturas', 'expense', 'subscriptions'),
    ('vestuario', 'Vestuário', 'expense', 'checkroom'),
    ('pets', 'Pets', 'expense', 'pets'),
    ('cuidados_pessoais', 'Cuidados pessoais', 'expense', 'spa'),
    ('outro', 'Outro', 'expense', 'more_horiz'),
    ('salario', 'Salário', 'income', 'payments'),
    ('renda_extra', 'Renda extra', 'income', 'trending_up'),
    ('outra_receita', 'Outra receita', 'income', 'more_horiz'),
  ];

  @override
  void seed(Batch batch, {bool onlyMissing = false}) {
    var order = 0;
    for (final (slug, name, kind, icon) in defaults) {
      batch.insert('categories', {
        'slug': slug,
        'name': name,
        'kind': kind,
        'icon': icon,
        'is_system': 1,
        'sort_order': order++,
      }, conflictAlgorithm: onlyMissing ? ConflictAlgorithm.ignore : null);
    }
  }
}
