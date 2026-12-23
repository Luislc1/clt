import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/app/app_dependencies.dart';
import 'package:clt/app/app_root.dart';
import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/core/widgets/dismiss_keyboard.dart';
import 'package:clt/features/settings/controllers/theme_controller.dart';

class CltApp extends StatelessWidget {
  const CltApp({super.key, required this.database, this.darkTheme = false});

  final AppDatabase database;
  final bool darkTheme;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: AppDependencies.providers(database, darkTheme: darkTheme),
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'CLT',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: context.watch<ThemeController>().isDark ? ThemeMode.dark : ThemeMode.light,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.overlayFor(Theme.of(context).brightness),
            child: DismissKeyboard(child: child!),
          ),
          home: const AppRoot(),
        ),
      ),
    );
  }
}
