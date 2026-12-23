import 'package:clt/features/backup/data/backup_file_store.dart';

class FakeBackupFileStore implements BackupFileStore {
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
    if (pickError case final error?) throw error;
    return picked;
  }
}
