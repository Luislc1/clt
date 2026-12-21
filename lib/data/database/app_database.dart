import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Abre o SQLite local, cria o schema e popula as categorias padrão.
/// Schema documentado em docs/ARQUITETURA.md §4.
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _name = 'clt.db';
  static const _version = 1;

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, _name),
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE categories (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        slug        TEXT NOT NULL UNIQUE,
        name        TEXT NOT NULL,
        kind        TEXT NOT NULL CHECK (kind IN ('expense','income')),
        icon        TEXT NOT NULL,
        is_system   INTEGER NOT NULL DEFAULT 1,
        sort_order  INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('''
      CREATE TABLE recurrences (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        kind                TEXT NOT NULL CHECK (kind IN ('subscription','fixed_bill','installment')),
        description         TEXT NOT NULL,
        place               TEXT,
        amount_cents        INTEGER NOT NULL CHECK (amount_cents > 0),
        first_amount_cents  INTEGER,
        category_id         INTEGER NOT NULL REFERENCES categories(id),
        custom_category     TEXT,
        channel             TEXT NOT NULL CHECK (channel IN ('in_person','online')),
        payment_method      TEXT,
        billing_day         INTEGER NOT NULL CHECK (billing_day BETWEEN 1 AND 31),
        start_date          TEXT NOT NULL,
        total_installments  INTEGER,
        end_date            TEXT,
        last_ref_month      TEXT,
        active              INTEGER NOT NULL DEFAULT 1,
        created_at          TEXT NOT NULL
      )''');
    batch.execute('''
      CREATE TABLE entries (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        type                TEXT NOT NULL CHECK (type IN ('expense','income')),
        amount_cents        INTEGER NOT NULL CHECK (amount_cents > 0),
        description         TEXT NOT NULL,
        place               TEXT,
        date                TEXT NOT NULL,
        category_id         INTEGER NOT NULL REFERENCES categories(id),
        custom_category     TEXT,
        channel             TEXT NOT NULL CHECK (channel IN ('in_person','online')),
        payment_method      TEXT,
        recurrence_id       INTEGER REFERENCES recurrences(id) ON DELETE SET NULL,
        installment_number  INTEGER,
        ref_month           TEXT,
        source              TEXT NOT NULL CHECK (source IN ('voice','manual','recurrence')),
        transcript          TEXT,
        created_at          TEXT NOT NULL,
        UNIQUE (recurrence_id, ref_month)
      )''');
    batch.execute('CREATE INDEX idx_entries_date ON entries(date)');
    batch.execute('CREATE INDEX idx_entries_category ON entries(category_id)');
    batch.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');

    var order = 0;
    for (final c in _seedCategories) {
      batch.insert('categories', {
        'slug': c.$1,
        'name': c.$2,
        'kind': c.$3,
        'icon': c.$4,
        'is_system': 1,
        'sort_order': order++,
      });
    }
    await batch.commit(noResult: true);
  }

  /// Migrações futuras: um `if (oldVersion < N)` por versão, nunca apagando dados (RNF-08).
  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // if (oldVersion < 2) { await db.execute('ALTER TABLE ...'); }
  }

  /// (slug, nome, tipo, ícone)
  static const List<(String, String, String, String)> _seedCategories = [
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
}
