import 'dart:convert';

import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/backup/models/backup_exception.dart';

class Backup {
  Backup({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
    this.format = currentFormat,
  });

  static const app = 'clt';

  static const currentFormat = 1;

  static const tableOrder = [
    'categories',
    'recurrences',
    'entries',
    'salaries',
    'reserve_movements',
    'settings',
  ];

  final int format;

  final int schemaVersion;
  final DateTime exportedAt;
  final Map<String, List<Map<String, Object?>>> tables;

  List<Map<String, Object?>> rows(String table) => tables[table] ?? const [];

  String get fileName => 'clt-backup-${Dates.toIso(exportedAt.toLocal())}.json';

  String get summary {
    String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
    final entries = rows('entries').length;
    final fixed = rows('recurrences').where((r) => r['active'] == 1).length;
    final reserve = rows('reserve_movements').length;
    final salaries = rows('salaries').length;
    final parts = [
      if (entries > 0) count(entries, 'lançamento', 'lançamentos'),
      if (fixed > 0) count(fixed, 'custo fixo', 'custos fixos'),
      if (reserve > 0) count(reserve, 'movimento da reserva', 'movimentos da reserva'),
      if (salaries > 0) count(salaries, 'salário', 'salários'),
    ];
    if (parts.isEmpty) return 'nenhum lançamento';
    if (parts.length == 1) return parts.single;
    return '${parts.sublist(0, parts.length - 1).join(', ')} e ${parts.last}';
  }

  String toJsonString() => const JsonEncoder.withIndent('  ').convert({
    'app': app,
    'formato': format,
    'versao_banco': schemaVersion,
    'exportado_em': exportedAt.toUtc().toIso8601String(),
    'tabelas': {for (final t in tableOrder) t: rows(t)},
  });

  static Backup parse(String text, {required int schemaVersion}) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const BackupException(BackupException.notBackup);
    }
    if (json is! Map<String, Object?> || json['app'] != app) {
      throw const BackupException(BackupException.notBackup);
    }
    final format = json['formato'];
    final schema = json['versao_banco'];
    final exported = json['exportado_em'];
    final exportedAt = exported is String ? DateTime.tryParse(exported) : null;
    if (format is! int || schema is! int || exportedAt == null) {
      throw const BackupException(BackupException.notBackup);
    }
    if (format > currentFormat || schema > schemaVersion) {
      throw const BackupException(BackupException.newerVersion);
    }
    final rawTables = json['tabelas'];
    if (rawTables is! Map<String, Object?>) {
      throw const BackupException(BackupException.damaged, detail: 'sem "tabelas"');
    }

    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in tableOrder) {
      final rows = rawTables[table];
      if (rows == null) continue;
      if (rows is! List) {
        throw BackupException(BackupException.damaged, detail: '$table não é uma lista');
      }
      final list = <Map<String, Object?>>[];
      for (final row in rows) {
        if (row is! Map<String, Object?> || !row.values.every(_isColumnValue)) {
          throw BackupException(BackupException.damaged, detail: 'linha inválida em $table');
        }
        list.add(row);
      }
      tables[table] = list;
    }
    return Backup(format: format, schemaVersion: schema, exportedAt: exportedAt, tables: tables);
  }

  static bool _isColumnValue(Object? v) => v == null || v is String || v is num;
}
