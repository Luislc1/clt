import 'package:clt/controllers/backup_controller.dart';
import 'package:clt/controllers/home_controller.dart';
import 'package:clt/controllers/settings_controller.dart';
import 'package:clt/controllers/theme_controller.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/data/database/app_database.dart';
import 'package:clt/data/repositories/backup_repository.dart';
import 'package:clt/data/repositories/entry_repository.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/data/repositories/reserve_repository.dart';
import 'package:clt/data/repositories/salary_repository.dart';
import 'package:clt/data/repositories/settings_repository.dart';
import 'package:clt/services/ai_service.dart';
import 'package:clt/services/backup_file_service.dart';
import 'package:clt/views/settings/settings_view.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'backup_test.dart' show fill, openTestDb;

/// O arquivo "escolhido" no seletor do sistema.
class _Files extends Fake implements BackupFileService {
  _Files(this.contents);
  final String contents;

  @override
  Future<String?> pick() async => contents;
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('pt_BR');
  });

  // Arquivos e banco de verdade ficam fora do testWidgets (o relógio falso não espera I/O).
  late AppDatabase db;
  late String file;
  late SettingsController settings;
  late ThemeController theme;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    // O backup vem de outro aparelho; este começa vazio.
    final other = await openTestDb('outro.db');
    await fill(other);
    file = (await BackupRepository(other).export(DateTime.utc(2026, 12, 22, 18))).toJsonString();
    db = await openTestDb('este.db');
    final settingsRepo = SettingsRepository(db);
    settings = SettingsController(settingsRepo, AiService());
    await settings.load();
    theme = ThemeController(settingsRepo);
  });

  testWidgets('Ajustes → Importar: mostra o resumo, "Voltar" não muda nada e '
      '"Substituir" troca os dados e recarrega nome e tema', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: theme),
          ChangeNotifierProvider(
            create: (_) => BackupController(BackupRepository(db), _Files(file)),
          ),
          ChangeNotifierProvider(
            create: (_) => HomeController(
              EntryRepository(db),
              RecurrenceRepository(db),
              SalaryRepository(db),
              ReserveRepository(db),
            ),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const SettingsView()),
      ),
    );
    await tester.pumpAndSettle();

    final import = find.text('Importar');
    await tester.scrollUntilVisible(import, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(import);
    await tester.pumpAndSettle();
    expect(find.text('SEUS DADOS'), findsOneWidget);
    expect(find.text('Exportar'), findsOneWidget);

    // Voltar: nada muda.
    await tester.tap(import);
    await tester.pumpAndSettle();
    expect(find.text('Substituir os dados?'), findsOneWidget);
    expect(
      find.textContaining(
        'Backup de 22/12/2026: 2 lançamentos, 1 custo fixo, 1 movimento da reserva e 1 salário.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => db.db.query('entries')), isEmpty);
    expect(theme.isDark, isFalse);

    // Substituir: os dados chegam e a tela acompanha.
    await tester.tap(import);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Substituir'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pumpAndSettle();

    expect(find.text('Backup importado'), findsOneWidget);
    final rows = await tester.runAsync(() => db.db.query('entries'));
    expect([for (final e in rows!) e['description']], containsAll(['TV', 'Aula de cerâmica']));
    expect(theme.isDark, isTrue);
    expect(settings.userName, 'Ana');
    // O campo do nome, no alto da tela, mostra o nome que veio no backup.
    final nameField = find.widgetWithText(TextField, 'Ana');
    await tester.scrollUntilVisible(nameField, -200, scrollable: find.byType(Scrollable).first);
    expect(nameField, findsOneWidget);
  });
}
