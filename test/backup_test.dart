import 'dart:convert';
import 'dart:io';

import 'package:clt/controllers/backup_controller.dart';
import 'package:clt/data/database/app_database.dart';
import 'package:clt/data/repositories/backup_repository.dart';
import 'package:clt/models/backup.dart';
import 'package:clt/services/backup_file_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Banco de verdade (SQLite pelo ffi) num arquivo temporário.
Future<AppDatabase> openTestDb(String name) async {
  final dir = await Directory.systemTemp.createTemp('clt_backup_');
  addTearDown(() => dir.delete(recursive: true));
  final db = await AppDatabase.openAt(p.join(dir.path, name), factory: databaseFactoryFfiNoIsolate);
  addTearDown(db.db.close);
  return db;
}

Future<int> categoryId(AppDatabase a, String slug) async =>
    (await a.db.query('categories', where: 'slug = ?', whereArgs: [slug])).single['id']! as int;

/// Um pouco de tudo: categoria criada, parcelado com o lançamento do mês, lançamento por voz,
/// salário, reserva e ajustes (inclusive um que é só do aparelho).
Future<void> fill(AppDatabase a) async {
  final db = a.db;
  const at = '2026-12-22T10:00:00';
  final hobbies = await db.insert('categories', {
    'slug': 'hobbies',
    'name': 'Hobbies',
    'kind': 'expense',
    'icon': 'brush',
    'is_system': 0,
    'sort_order': 99,
  });
  final transporte = await categoryId(a, 'transporte');
  final tv = await db.insert('recurrences', {
    'kind': 'installment',
    'description': 'TV',
    'amount_cents': 30000,
    'category_id': transporte,
    'channel': 'online',
    'payment_method': 'credit',
    'billing_day': 22,
    'start_date': '2026-12-22',
    'total_installments': 10,
    'last_ref_month': '2026-12',
    'active': 1,
    'created_at': at,
  });
  await db.insert('entries', {
    'type': 'expense',
    'amount_cents': 30000,
    'description': 'TV',
    'date': '2026-12-22',
    'category_id': transporte,
    'channel': 'online',
    'payment_method': 'credit',
    'recurrence_id': tv,
    'installment_number': 1,
    'ref_month': '2026-12',
    'source': 'recurrence',
    'created_at': at,
  });
  await db.insert('entries', {
    'type': 'expense',
    'amount_cents': 8000,
    'description': 'Aula de cerâmica',
    'date': '2026-12-20',
    'category_id': hobbies,
    'custom_category': 'Hobbies',
    'channel': 'in_person',
    'source': 'voice',
    'transcript': 'Paguei 80 na aula de cerâmica',
    'created_at': at,
  });
  await db.insert('salaries', {'ref_month': '2026-12', 'amount_cents': 450000, 'updated_at': at});
  await db.insert('reserve_movements', {
    'kind': 'deposit',
    'amount_cents': 50000,
    'date': '2026-12-10',
    'created_at': at,
    'source': 'voice',
  });
  await db.insert('settings', {'key': 'theme', 'value': 'dark'});
  await db.insert('settings', {'key': 'user_name', 'value': 'Ana'});
  await db.insert('settings', {'key': 'onboarding_done', 'value': '1'});
}

Future<Map<String, List<Map<String, Object?>>>> dump(AppDatabase a) async => {
  for (final t in Backup.tableOrder)
    t: [for (final row in await a.db.query(t, orderBy: 'rowid')) Map.of(row)],
};

void main() {
  setUpAll(sqfliteFfiInit);

  group('arquivo de backup', () {
    String file({
      Object? app = 'clt',
      Object? format = 1,
      Object? schema = 4,
      Object? tables = const {},
    }) => jsonEncode({
      'app': app,
      'formato': format,
      'versao_banco': schema,
      'exportado_em': '2026-12-22T18:02:00.000Z',
      'tabelas': tables,
    });

    BackupException errorOf(String text) {
      try {
        Backup.parse(text, schemaVersion: 4);
      } on BackupException catch (e) {
        return e;
      }
      fail('deveria recusar: $text');
    }

    test('recusa o que não é backup do CLT', () {
      expect(errorOf('não é json').message, BackupException.notBackup);
      expect(errorOf('[1, 2]').message, BackupException.notBackup);
      expect(errorOf(file(app: 'outro')).message, BackupException.notBackup);
      expect(errorOf(file(format: '1')).message, BackupException.notBackup);
    });

    test('recusa backup de versão mais nova do app', () {
      expect(errorOf(file(format: 2)).message, BackupException.newerVersion);
      expect(errorOf(file(schema: 5)).message, BackupException.newerVersion);
    });

    test('recusa tabela danificada', () {
      expect(errorOf(file(tables: {'entries': 'x'})).message, BackupException.damaged);
      expect(
        errorOf(
          file(
            tables: {
              'entries': [
                {
                  'id': 1,
                  'description': {'aninhado': true},
                },
              ],
            },
          ),
        ).message,
        BackupException.damaged,
      );
    });

    test('tabela que falta conta como vazia; backup de banco antigo é aceito', () {
      final b = Backup.parse(file(schema: 3, tables: {'salaries': []}), schemaVersion: 4);
      expect(b.schemaVersion, 3);
      expect(b.rows('entries'), isEmpty);
      expect(b.exportedAt, DateTime.utc(2026, 12, 22, 18, 2));
    });

    test('resumo para a confirmação', () {
      Backup with_(Map<String, int> counts) => Backup(
        schemaVersion: 4,
        exportedAt: DateTime(2026, 12, 22),
        tables: {
          for (final e in counts.entries)
            e.key: List.generate(e.value, (i) => {'id': i, 'active': 1}),
        },
      );
      expect(with_({}).summary, 'nenhum lançamento');
      expect(with_({'entries': 1}).summary, '1 lançamento');
      expect(
        with_({'entries': 134, 'recurrences': 1, 'salaries': 3}).summary,
        '134 lançamentos, 1 custo fixo e 3 salários',
      );
      expect(
        with_({'reserve_movements': 2, 'salaries': 1}).summary,
        '2 movimentos da reserva e 1 salário',
      );
      expect(with_({}).fileName, 'clt-backup-2026-12-22.json');
    });
  });

  group('banco', () {
    test(
      'exporta tudo e importa igual em outro aparelho, sem levar o que é só do aparelho',
      () async {
        final a = await openTestDb('a.db');
        await fill(a);
        final json = (await BackupRepository(a).export(DateTime.utc(2026, 12, 22, 18)))
            .toJsonString();
        expect(json, isNot(contains('onboarding_done')));
        expect(json, isNot(contains('api_key')));

        // O outro aparelho já tinha dados: somem todos, menos o que é só dele.
        final b = await openTestDb('b.db');
        await b.db.insert('salaries', {
          'ref_month': '2026-11',
          'amount_cents': 1,
          'updated_at': 'x',
        });
        await b.db.insert('settings', {'key': 'theme', 'value': 'light'});
        await b.db.insert('settings', {'key': 'onboarding_done', 'value': 'deste aparelho'});

        await BackupRepository(b).restore(Backup.parse(json, schemaVersion: AppDatabase.version));

        final before = await dump(a);
        final after = await dump(b);
        for (final t in Backup.tableOrder.where((t) => t != 'settings')) {
          expect(after[t], before[t], reason: t);
        }
        expect(
          after['settings'],
          unorderedEquals([
            {'key': 'theme', 'value': 'dark'},
            {'key': 'user_name', 'value': 'Ana'},
            {'key': 'onboarding_done', 'value': 'deste aparelho'},
          ]),
        );

        // Depois de importar, o banco continua aceitando lançamentos novos.
        await b.db.insert('entries', {
          'type': 'expense',
          'amount_cents': 100,
          'description': 'Café',
          'date': '2026-12-23',
          'category_id': await categoryId(b, 'alimentacao'),
          'channel': 'in_person',
          'source': 'manual',
          'created_at': 'x',
        });
      },
    );

    test('backup com uma linha que o banco recusa não muda nada', () async {
      final b = await openTestDb('b.db');
      await fill(b);
      final before = await dump(b);
      final broken = Backup(
        schemaVersion: AppDatabase.version,
        exportedAt: DateTime(2026, 12, 22),
        tables: {
          'entries': [
            {
              'id': 1,
              'type': 'expense',
              'amount_cents': 100,
              'description': 'Sem categoria',
              'date': '2026-12-22',
              'category_id': 999, // não existe
              'channel': 'in_person',
              'source': 'manual',
              'created_at': 'x',
            },
          ],
        },
      );

      await expectLater(
        BackupRepository(b).restore(broken),
        throwsA(
          isA<BackupException>()
              .having((e) => e.message, 'message', BackupException.damaged)
              .having((e) => e.detail, 'detail', 'SQLite: FOREIGN KEY'),
        ),
      );
      expect(await dump(b), before);
    });

    test('backup de versão antiga: coluna nova usa o padrão e categorias padrão voltam', () async {
      final b = await openTestDb('b.db');
      final old = Backup(
        schemaVersion: 3, // antes de reserve_movements.source
        exportedAt: DateTime(2026, 6, 1),
        tables: {
          'categories': [
            {
              'id': 7,
              'slug': 'transporte',
              'name': 'Transporte',
              'kind': 'expense',
              'icon': 'directions_car',
              'is_system': 1,
              'sort_order': 2,
            },
          ],
          'reserve_movements': [
            {
              'id': 1,
              'kind': 'deposit',
              'amount_cents': 1000,
              'date': '2026-05-01',
              'created_at': 'x',
              'coluna_de_outra_versao': 'ignorada',
            },
          ],
        },
      );

      await BackupRepository(b).restore(old);

      final reserve = await b.db.query('reserve_movements');
      expect(reserve.single['source'], 'manual');
      final categories = await b.db.query('categories');
      expect(categories, hasLength(17)); // as 17 padrão, sem duplicar a do backup
      expect(await categoryId(b, 'transporte'), 7);
    });

    test('recusa restaurar backup de banco mais novo', () async {
      final b = await openTestDb('b.db');
      final newer = Backup(schemaVersion: 99, exportedAt: DateTime(2027), tables: const {});
      await expectLater(
        BackupRepository(b).restore(newer),
        throwsA(isA<BackupException>().having((e) => e.message, 'm', BackupException.newerVersion)),
      );
    });
  });

  group('controller', () {
    late _Repo repo;
    late _Files files;
    late BackupController c;

    setUp(() {
      repo = _Repo();
      files = _Files();
      c = BackupController(repo, files, now: () => DateTime(2026, 12, 22, 15));
    });

    test('exportar salva o arquivo com o nome do dia; cancelar não avisa nada', () async {
      expect(await c.export(), isTrue);
      expect(files.savedName, 'clt-backup-2026-12-22.json');
      expect((jsonDecode(files.savedContents!) as Map)['app'], 'clt');
      expect(c.busy, isFalse);

      files.saveResult = false;
      expect(await c.export(), isFalse);
    });

    test('escolher o arquivo: cancelar, arquivo errado e erro inesperado', () async {
      files.picked = null;
      expect(await c.pick(), isNull);

      files.picked = '{"app": "outro"}';
      await expectLater(
        c.pick(),
        throwsA(isA<BackupException>().having((e) => e.message, 'm', BackupException.notBackup)),
      );

      files.pickError = StateError('plugin');
      await expectLater(
        c.pick(),
        throwsA(
          isA<BackupException>()
              .having((e) => e.message, 'm', 'Não foi possível abrir o arquivo. Tente de novo.')
              .having((e) => e.detail, 'detail', 'StateError'),
        ),
      );
      expect(c.busy, isFalse);
    });

    test('escolher um backup válido devolve o resumo sem mudar nada', () async {
      files.picked = Backup(
        schemaVersion: 4,
        exportedAt: DateTime(2026, 12, 1),
        tables: {
          'entries': [
            {'id': 1},
          ],
        },
      ).toJsonString();

      final backup = await c.pick();

      expect(backup!.summary, '1 lançamento');
      expect(repo.restored, isNull);
      await c.restore(backup);
      expect(repo.restored, same(backup));
    });
  });
}

class _Repo extends Fake implements BackupRepository {
  Backup? restored;

  @override
  int get schemaVersion => 4;

  @override
  Future<Backup> export(DateTime now) async =>
      Backup(schemaVersion: 4, exportedAt: now, tables: const {});

  @override
  Future<void> restore(Backup backup) async => restored = backup;
}

class _Files extends Fake implements BackupFileService {
  bool saveResult = true;
  String? savedName;
  String? savedContents;
  String? picked;
  Object? pickError;

  @override
  Future<bool> save(String fileName, String contents) async {
    savedName = fileName;
    savedContents = contents;
    return saveResult;
  }

  @override
  Future<String?> pick() async {
    if (pickError != null) throw pickError!;
    return picked;
  }
}
