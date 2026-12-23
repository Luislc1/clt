import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/settings/controllers/theme_controller.dart';
import 'package:clt/features/settings/data/key_value_profile_repository.dart';
import 'package:clt/features/settings/data/key_value_theme_repository.dart';
import 'package:clt/features/settings/views/settings_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late TestDependencies deps;

  final backupFile = Backup(
    schemaVersion: 4,
    exportedAt: DateTime(2026, 12, 22, 12),
    tables: {
      'entries': [
        {'id': 1},
        {'id': 2},
      ],
      'salaries': [
        {'ref_month': '2026-12'},
      ],
    },
  ).toJsonString();

  Future<void> pumpSettings(WidgetTester tester) => tester.pumpApp(
    const SettingsView(),
    providers: deps.providers(),
    size: const Size(400, 2400),
  );

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  setUp(() {
    deps = TestDependencies()..backupFiles.picked = backupFile;
  });

  group('SettingsView perfil e aparência', () {
    testWidgets('salvar o nome mostra a confirmação', (tester) async {
      // Arrange
      await pumpSettings(tester);

      // Act
      await tester.enterText(find.widgetWithText(TextField, 'Seu nome'), 'Ana');
      await tapAndSettle(tester, find.byTooltip('Salvar nome'));

      // Assert
      expect(find.text('Nome salvo'), findsOneWidget);
      expect(deps.store.values[KeyValueProfileRepository.key], 'Ana');
    });

    testWidgets('escolher "Escuro" troca o tema e salva', (tester) async {
      // Arrange
      await pumpSettings(tester);

      // Act
      await tapAndSettle(tester, find.text('Escuro'));

      // Assert
      final context = tester.element(find.byType(SettingsView));
      expect(Provider.of<ThemeController>(context, listen: false).isDark, isTrue);
      expect(deps.store.values[KeyValueThemeRepository.key], 'dark');
    });
  });

  group('SettingsView seus dados', () {
    testWidgets('exportar salva o arquivo e avisa', (tester) async {
      // Arrange
      await pumpSettings(tester);

      // Act
      await tapAndSettle(tester, find.text('Exportar'));

      // Assert
      expect(find.text('Backup salvo'), findsOneWidget);
      expect(deps.backupFiles.savedName, startsWith('clt-backup-'));
    });

    testWidgets('importar pede confirmação mostrando o resumo do arquivo', (tester) async {
      // Arrange
      await pumpSettings(tester);

      // Act
      await tapAndSettle(tester, find.text('Importar'));

      // Assert
      expect(find.text('Substituir os dados?'), findsOneWidget);
      expect(
        find.textContaining('Backup de 22/12/2026: 2 lançamentos e 1 salário.'),
        findsOneWidget,
      );
    });

    testWidgets('"Voltar" fecha a confirmação sem mudar nada', (tester) async {
      // Arrange
      await pumpSettings(tester);
      await tapAndSettle(tester, find.text('Importar'));

      // Act
      await tapAndSettle(tester, find.text('Voltar'));

      // Assert
      expect(find.text('Substituir os dados?'), findsNothing);
      expect(deps.backups.restored, isNull);
    });

    testWidgets('"Substituir" importa e recarrega nome e tema', (tester) async {
      // Arrange
      deps.backups.onRestore = (_) async {
        await deps.profile.setUserName('Ana');
        await deps.theme.setDark(true);
      };
      await pumpSettings(tester);
      await tapAndSettle(tester, find.text('Importar'));

      // Act
      await tapAndSettle(tester, find.text('Substituir'));

      // Assert
      final context = tester.element(find.byType(SettingsView));
      expect(find.text('Backup importado'), findsOneWidget);
      expect(deps.backups.restored, isNotNull);
      expect(find.widgetWithText(TextField, 'Ana'), findsOneWidget);
      expect(Provider.of<ThemeController>(context, listen: false).isDark, isTrue);
    });
  });
}
