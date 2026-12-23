import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'package:clt/features/backup/data/backup_file_store.dart';
import 'package:clt/features/backup/models/backup_exception.dart';

class FilePickerBackupFileStore implements BackupFileStore {
  const FilePickerBackupFileStore();

  static const maxBytes = 20 * 1024 * 1024;

  @override
  Future<bool> save(String fileName, String contents) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(contents)),
      mimeType: 'application/json',
      dialogTitle: 'Salvar backup do CLT',
    );
    return uri != null;
  }

  @override
  Future<String?> pick() async {
    final file = await FilePicker.pickFile(dialogTitle: 'Escolha o backup do CLT');
    if (file == null) return null;
    final size = file.lengthSync() ?? await file.length();
    if (size != null && size > maxBytes) {
      throw const BackupException(BackupException.notBackup, detail: 'arquivo grande demais');
    }
    try {
      return utf8.decode(await file.readAsBytes());
    } on FormatException {
      throw const BackupException(BackupException.notBackup, detail: 'não é texto UTF-8');
    }
  }
}
