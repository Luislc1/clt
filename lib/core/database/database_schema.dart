import 'package:sqflite/sqflite.dart';

import 'package:clt/core/database/migration.dart';

abstract final class DatabaseSchema {
  static const _base = [
    '''
      CREATE TABLE categories (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        slug        TEXT NOT NULL UNIQUE,
        name        TEXT NOT NULL,
        kind        TEXT NOT NULL CHECK (kind IN ('expense','income')),
        icon        TEXT NOT NULL,
        is_system   INTEGER NOT NULL DEFAULT 1,
        sort_order  INTEGER NOT NULL DEFAULT 0
      )''',
    '''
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
      )''',
    '''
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
      )''',
    'CREATE INDEX idx_entries_date ON entries(date)',
    'CREATE INDEX idx_entries_category ON entries(category_id)',
    'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
  ];

  static const migrations = [
    Migration(2, [
      '''
      CREATE TABLE salaries (
        ref_month     TEXT PRIMARY KEY,
        amount_cents  INTEGER NOT NULL CHECK (amount_cents > 0),
        updated_at    TEXT NOT NULL
      )''',
    ]),
    Migration(3, [
      '''
      CREATE TABLE reserve_movements (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        kind          TEXT NOT NULL CHECK (kind IN ('deposit','withdraw','adjust')),
        amount_cents  INTEGER NOT NULL CHECK (amount_cents != 0),
        date          TEXT NOT NULL,
        note          TEXT,
        created_at    TEXT NOT NULL
      )''',
      'CREATE INDEX idx_reserve_date ON reserve_movements(date)',
    ]),
    Migration(4, [
      "ALTER TABLE reserve_movements ADD COLUMN source TEXT NOT NULL DEFAULT 'manual' "
          "CHECK (source IN ('voice','manual'))",
    ]),
  ];

  static int get version => migrations.last.version;

  static void create(Batch batch) => createAt(batch, version);

  static void createAt(Batch batch, int targetVersion) {
    for (final statement in _base) {
      batch.execute(statement);
    }
    for (final migration in migrations.where((m) => m.version <= targetVersion)) {
      migration.apply(batch);
    }
  }

  static void upgrade(Batch batch, int fromVersion) {
    for (final migration in migrations.where((m) => m.version > fromVersion)) {
      migration.apply(batch);
    }
  }
}
