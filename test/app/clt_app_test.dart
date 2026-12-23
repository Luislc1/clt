import 'package:clt/app/clt_app.dart';
import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/storage/sqlite_key_value_store.dart';
import 'package:clt/features/assistant/data/key_value_onboarding_repository.dart';
import 'package:clt/features/assistant/views/api_key_view.dart';
import 'package:clt/features/home/views/home_view.dart';
import 'package:clt/features/settings/data/key_value_theme_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase database;

  Future<void> pumpRealApp(WidgetTester tester, {bool dark = false}) async {
    await tester.pumpWidget(CltApp(database: database, darkTheme: dark));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    database = await openTestDatabase();
  });

  group('CltApp com as dependências reais', () {
    testWidgets('primeira abertura sem chave mostra a configuração da IA', (tester) async {
      // Arrange
      final view = find.byWidgetPredicate((w) => w is ApiKeyView && w.isOnboarding);

      // Act
      await pumpRealApp(tester);

      // Assert
      expect(tester.takeException(), isNull);
      expect(view, findsOneWidget);
    });

    testWidgets('depois de pular a configuração abre a tela inicial', (tester) async {
      // Arrange
      await SqliteKeyValueStore(database).write(KeyValueOnboardingRepository.key, '1');

      // Act
      await pumpRealApp(tester);

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(HomeView), findsOneWidget);
    });

    testWidgets('abre no tema escuro quando ele foi salvo', (tester) async {
      // Arrange
      await KeyValueThemeRepository(SqliteKeyValueStore(database)).setDark(true);

      // Act
      await pumpRealApp(tester, dark: true);

      // Assert
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
    });
  });
}
