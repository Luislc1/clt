import 'dart:convert';

import '../core/utils/dates.dart';

/// Erro do backup, já com a mensagem em português para mostrar na tela.
class BackupException implements Exception {
  const BackupException(this.message, {this.detail});

  final String message;

  /// Detalhe técnico para diagnóstico (nunca com dados da pessoa).
  final String? detail;

  static const notBackup = 'Esse arquivo não é um backup do CLT.';
  static const newerVersion =
      'Esse backup veio de uma versão mais nova do CLT. Atualize o app e tente de novo.';
  static const damaged = 'O backup está danificado e não pôde ser importado. Nada foi alterado.';

  @override
  String toString() => 'BackupException($message${detail == null ? '' : ', $detail'})';
}

/// Cópia de todos os dados do app num arquivo JSON (Ajustes → Seus dados).
///
/// ```json
/// {"app": "clt", "formato": 1, "versao_banco": 4, "exportado_em": "2026-12-22T18:02:00.000Z",
///  "tabelas": {"categories": [...], "recurrences": [...], "entries": [...], ...}}
/// ```
///
/// Cada tabela é a lista das linhas do SQLite, com os nomes de coluna do banco
/// (docs/ARQUITETURA.md §4). A chave da IA não entra: ela fica só no armazenamento seguro.
class Backup {
  Backup({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
    this.format = currentFormat,
  });

  static const app = 'clt';

  /// Versão do formato do arquivo. Suba só se a estrutura do JSON mudar.
  static const currentFormat = 1;

  /// Tabelas na ordem de gravação: quem é referenciado vem antes de quem referencia.
  static const tableOrder = [
    'categories',
    'recurrences',
    'entries',
    'salaries',
    'reserve_movements',
    'settings',
  ];

  final int format;

  /// Versão do schema do banco que gerou o arquivo ([AppDatabase.version]).
  final int schemaVersion;
  final DateTime exportedAt;
  final Map<String, List<Map<String, Object?>>> tables;

  List<Map<String, Object?>> rows(String table) => tables[table] ?? const [];

  String get fileName => 'clt-backup-${Dates.toIso(exportedAt.toLocal())}.json';

  /// "134 lançamentos, 6 custos fixos e 3 salários".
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

  /// Lê e confere o arquivo. [schemaVersion] é a versão do banco deste app: um backup
  /// de um banco mais novo é recusado. Tabela que falta conta como vazia.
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

  /// O SQLite só guarda texto, número e nulo.
  static bool _isColumnValue(Object? v) => v == null || v is String || v is num;
}
