import 'package:flutter/foundation.dart';

import 'package:clt/core/events/data_changes.dart';
import 'package:clt/features/backup/data/backup_file_store.dart';
import 'package:clt/features/backup/data/backup_repository.dart';
import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/backup/models/backup_exception.dart';

class BackupController extends ChangeNotifier {
  BackupController(this._repository, this._files, this._changes, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final BackupRepository _repository;
  final BackupFileStore _files;
  final DataChangeNotifier _changes;
  final DateTime Function() _now;

  bool busy = false;

  Future<bool> export() => _run(() async {
    final backup = await _repository.export(_now());
    return _files.save(backup.fileName, backup.toJsonString());
  }, 'Não foi possível salvar o backup. Tente de novo.');

  Future<Backup?> pick() => _run(() async {
    final text = await _files.pick();
    return text == null ? null : Backup.parse(text, schemaVersion: _repository.schemaVersion);
  }, 'Não foi possível abrir o arquivo. Tente de novo.');

  Future<void> restore(Backup backup) => _run(() async {
    await _repository.restore(backup);
    _changes.dataChanged();
  }, 'Não foi possível importar o backup. Nada foi alterado.');

  Future<T> _run<T>(Future<T> Function() action, String fallback) async {
    busy = true;
    notifyListeners();
    try {
      return await action();
    } on BackupException {
      rethrow;
    } catch (e) {
      throw BackupException(fallback, detail: e.runtimeType.toString());
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
