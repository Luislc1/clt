import 'package:clt/features/backup/data/backup_repository.dart';
import 'package:clt/features/backup/models/backup.dart';

class FakeBackupRepository implements BackupRepository {
  Backup? restored;
  Future<void> Function(Backup backup)? onRestore;

  @override
  int get schemaVersion => 4;

  @override
  Future<Backup> export(DateTime now) async =>
      Backup(schemaVersion: schemaVersion, exportedAt: now, tables: const {});

  @override
  Future<void> restore(Backup backup) async {
    restored = backup;
    await onRestore?.call(backup);
  }
}
