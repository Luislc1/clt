import 'package:flutter/foundation.dart';

import '../data/repositories/backup_repository.dart';
import '../models/backup.dart';
import '../services/backup_file_service.dart';

/// Exportar e importar o backup (Ajustes → Seus dados, RF-15).
/// Todo erro chega à View como [BackupException], com a mensagem pronta.
class BackupController extends ChangeNotifier {
  BackupController(this._repo, this._files, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final BackupRepository _repo;
  final BackupFileService _files;
  final DateTime Function() _now;

  /// Exportando, escolhendo o arquivo ou importando: os botões ficam desativados.
  bool busy = false;

  /// Gera o arquivo e pergunta onde salvar. false: a pessoa cancelou.
  Future<bool> export() => _run(() async {
    final backup = await _repo.export(_now());
    return _files.save(backup.fileName, backup.toJsonString());
  }, 'Não foi possível salvar o backup. Tente de novo.');

  /// Abre o arquivo e confere se é um backup. null: a pessoa cancelou.
  /// Não muda nada: a View mostra o resumo e pede confirmação antes de [restore].
  Future<Backup?> pick() => _run(() async {
    final text = await _files.pick();
    return text == null ? null : Backup.parse(text, schemaVersion: _repo.schemaVersion);
  }, 'Não foi possível abrir o arquivo. Tente de novo.');

  /// Troca todos os dados pelos do backup. Se falhar, nada muda.
  Future<void> restore(Backup backup) =>
      _run(() => _repo.restore(backup), 'Não foi possível importar o backup. Nada foi alterado.');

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
