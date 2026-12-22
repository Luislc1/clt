import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../models/backup.dart';

/// Salva e abre o arquivo de backup pelo seletor de arquivos do sistema
/// (app Arquivos no iPhone, seletor de documentos no Android). Não precisa de permissão.
class BackupFileService {
  const BackupFileService();

  /// Maior que isso não é um backup do CLT: evita ler um vídeo inteiro na memória.
  static const maxBytes = 20 * 1024 * 1024;

  /// Pergunta onde salvar. false: a pessoa cancelou.
  Future<bool> save(String fileName, String contents) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(contents)),
      mimeType: 'application/json',
      dialogTitle: 'Salvar backup do CLT',
    );
    return uri != null;
  }

  /// Pergunta qual arquivo abrir e devolve o texto dele. null: a pessoa cancelou.
  /// Aceita qualquer tipo de arquivo: no Android, um .json baixado às vezes chega
  /// sem o tipo certo e ficaria escondido. O conteúdo é conferido depois.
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
