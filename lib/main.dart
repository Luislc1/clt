import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/settings_repository.dart';

/// Bootstrap: locale pt_BR, abre o banco, lê o tema salvo e roda o app.
/// O motor de recorrência roda no primeiro `HomeController.refresh()`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');

  final database = await AppDatabase.open();
  final dark = await SettingsRepository(database).darkTheme();
  SystemChrome.setSystemUIOverlayStyle(
    AppTheme.overlayFor(dark ? Brightness.dark : Brightness.light),
  );
  runApp(CltApp(database: database, darkTheme: dark));
}
