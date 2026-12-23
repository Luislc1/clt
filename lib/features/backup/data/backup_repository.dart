import 'package:clt/features/backup/models/backup.dart';

abstract interface class BackupRepository {
  int get schemaVersion;

  Future<Backup> export(DateTime now);

  Future<void> restore(Backup backup);
}
