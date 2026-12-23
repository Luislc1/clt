import 'dart:convert';

import 'package:clt/features/backup/controllers/backup_controller.dart';
import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/backup/models/backup_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/data_change_spy.dart';
import '../../../support/fakes/fake_backup_file_store.dart';
import '../../../support/fakes/fake_backup_repository.dart';

void main() {
  late FakeBackupRepository repository;
  late FakeBackupFileStore files;
  late DataChangeSpy changes;
  late BackupController controller;

  setUp(() {
    repository = FakeBackupRepository();
    files = FakeBackupFileStore();
    changes = DataChangeSpy();
    controller = BackupController(
      repository,
      files,
      changes,
      now: () => DateTime(2026, 12, 22, 15),
    );
  });

  group('BackupController.export', () {
    test('salva o arquivo com o nome do dia', () async {
      // Arrange
      files.saveResult = true;

      // Act
      final saved = await controller.export();

      // Assert
      expect(saved, isTrue);
      expect(files.savedName, 'clt-backup-2026-12-22.json');
      expect((jsonDecode(files.savedContents!) as Map)['app'], 'clt');
      expect(controller.busy, isFalse);
    });

    test('cancelar a escolha do lugar não conta como salvo', () async {
      // Arrange
      files.saveResult = false;

      // Act
      final saved = await controller.export();

      // Assert
      expect(saved, isFalse);
    });
  });

  group('BackupController.pick', () {
    test('cancelar a escolha do arquivo não devolve nada', () async {
      // Arrange
      files.picked = null;

      // Act
      final backup = await controller.pick();

      // Assert
      expect(backup, isNull);
    });

    test('arquivo que não é backup é recusado', () async {
      // Arrange
      files.picked = '{"app": "outro"}';

      // Act
      final result = controller.pick();

      // Assert
      await expectLater(
        result,
        throwsA(isA<BackupException>().having((e) => e.message, 'm', BackupException.notBackup)),
      );
    });

    test('erro inesperado vira mensagem amigável com o tipo do erro', () async {
      // Arrange
      files.pickError = StateError('plugin');

      // Act
      final result = controller.pick();

      // Assert
      await expectLater(
        result,
        throwsA(
          isA<BackupException>()
              .having((e) => e.message, 'm', 'Não foi possível abrir o arquivo. Tente de novo.')
              .having((e) => e.detail, 'detail', 'StateError'),
        ),
      );
      expect(controller.busy, isFalse);
    });

    test('backup válido devolve o resumo sem mudar nada', () async {
      // Arrange
      files.picked = Backup(
        schemaVersion: 4,
        exportedAt: DateTime(2026, 12, 1),
        tables: {
          'entries': [
            {'id': 1},
          ],
        },
      ).toJsonString();

      // Act
      final backup = await controller.pick();

      // Assert
      expect(backup!.summary, '1 lançamento');
      expect(repository.restored, isNull);
    });
  });

  group('BackupController.restore', () {
    test('restaura o backup e avisa as outras telas', () async {
      // Arrange
      final backup = Backup(schemaVersion: 4, exportedAt: DateTime(2026, 12, 1), tables: const {});

      // Act
      await controller.restore(backup);

      // Assert
      expect(repository.restored, same(backup));
      expect(changes.count, 1);
    });
  });
}
