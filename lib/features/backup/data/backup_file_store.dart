abstract interface class BackupFileStore {
  Future<bool> save(String fileName, String contents);

  Future<String?> pick();
}
