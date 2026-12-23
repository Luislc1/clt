import 'dart:convert';

import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/backup/models/backup_exception.dart';
import 'package:flutter_test/flutter_test.dart';

String _file({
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

Backup _withCounts(Map<String, int> counts) => Backup(
  schemaVersion: 4,
  exportedAt: DateTime(2026, 12, 22),
  tables: {
    for (final MapEntry(key: table, value: count) in counts.entries)
      table: List.generate(count, (i) => {'id': i, 'active': 1}),
  },
);

Matcher _refusedWith(String message) =>
    throwsA(isA<BackupException>().having((e) => e.message, 'message', message));

void main() {
  group('Backup.parse', () {
    final notBackup = {
      'texto que não é JSON': 'não é json',
      'JSON que não é objeto': '[1, 2]',
      'arquivo de outro app': _file(app: 'outro'),
      'formato com tipo errado': _file(format: '1'),
    };

    for (final MapEntry(key: name, value: text) in notBackup.entries) {
      test('recusa $name', () {
        // Arrange
        final input = text;

        // Act
        Backup parse() => Backup.parse(input, schemaVersion: 4);

        // Assert
        expect(parse, _refusedWith(BackupException.notBackup));
      });
    }

    final newer = {'formato mais novo': _file(format: 2), 'banco mais novo': _file(schema: 5)};

    for (final MapEntry(key: name, value: text) in newer.entries) {
      test('recusa $name que o app', () {
        // Arrange
        final input = text;

        // Act
        Backup parse() => Backup.parse(input, schemaVersion: 4);

        // Assert
        expect(parse, _refusedWith(BackupException.newerVersion));
      });
    }

    final damaged = {
      'tabela que não é lista': _file(tables: {'entries': 'x'}),
      'coluna com valor aninhado': _file(
        tables: {
          'entries': [
            {
              'id': 1,
              'description': {'aninhado': true},
            },
          ],
        },
      ),
    };

    for (final MapEntry(key: name, value: text) in damaged.entries) {
      test('recusa $name', () {
        // Arrange
        final input = text;

        // Act
        Backup parse() => Backup.parse(input, schemaVersion: 4);

        // Assert
        expect(parse, _refusedWith(BackupException.damaged));
      });
    }

    test('aceita backup de banco antigo e trata tabela ausente como vazia', () {
      // Arrange
      final text = _file(schema: 3, tables: {'salaries': <Object>[]});

      // Act
      final backup = Backup.parse(text, schemaVersion: 4);

      // Assert
      expect(backup.schemaVersion, 3);
      expect(backup.rows('entries'), isEmpty);
      expect(backup.exportedAt, DateTime.utc(2026, 12, 22, 18, 2));
    });

    test('lê de volta o que foi exportado', () {
      // Arrange
      final original = _withCounts({'entries': 2});

      // Act
      final parsed = Backup.parse(original.toJsonString(), schemaVersion: 4);

      // Assert
      expect(parsed.rows('entries'), original.rows('entries'));
    });
  });

  group('Backup.summary', () {
    final cases = {
      <String, int>{}: 'nenhum lançamento',
      {'entries': 1}: '1 lançamento',
      {'entries': 134, 'recurrences': 1, 'salaries': 3}:
          '134 lançamentos, 1 custo fixo e 3 salários',
      {'reserve_movements': 2, 'salaries': 1}: '2 movimentos da reserva e 1 salário',
    };

    for (final MapEntry(key: counts, value: expected) in cases.entries) {
      test('resume como "$expected"', () {
        // Arrange
        final backup = _withCounts(counts);

        // Act
        final summary = backup.summary;

        // Assert
        expect(summary, expected);
      });
    }
  });

  group('Backup.fileName', () {
    test('usa a data da exportação', () {
      // Arrange
      final backup = _withCounts({});

      // Act
      final name = backup.fileName;

      // Assert
      expect(name, 'clt-backup-2026-12-22.json');
    });
  });
}
