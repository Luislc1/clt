class BackupException implements Exception {
  const BackupException(this.message, {this.detail});

  final String message;

  final String? detail;

  static const notBackup = 'Esse arquivo não é um backup do CLT.';
  static const newerVersion =
      'Esse backup veio de uma versão mais nova do CLT. Atualize o app e tente de novo.';
  static const damaged = 'O backup está danificado e não pôde ser importado. Nada foi alterado.';

  @override
  String toString() => 'BackupException($message${detail == null ? '' : ', $detail'})';
}
