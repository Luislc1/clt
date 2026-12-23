import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:clt/app/app_dependencies.dart';
import 'package:clt/app/clt_app.dart';
import 'package:clt/app/fresh_install_cleanup.dart';
import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/storage/secure_secret_store.dart';
import 'package:clt/core/storage/sqlite_key_value_store.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/settings/data/key_value_theme_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');

  final database = await AppDatabase.open(seeders: AppDependencies.seeders);
  await const FreshInstallCleanup(SecureApiKeyRepository(SecureSecretStore())).run(database);
  final dark = await KeyValueThemeRepository(SqliteKeyValueStore(database)).isDark();
  SystemChrome.setSystemUIOverlayStyle(
    AppTheme.overlayFor(dark ? Brightness.dark : Brightness.light),
  );
  runApp(CltApp(database: database, darkTheme: dark));
}
