import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'controllers/backup_controller.dart';
import 'controllers/home_controller.dart';
import 'controllers/investments_controller.dart';
import 'controllers/recurrences_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/theme_controller.dart';
import 'controllers/voice_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/backup_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/entry_repository.dart';
import 'data/repositories/recurrence_repository.dart';
import 'data/repositories/reserve_repository.dart';
import 'data/repositories/salary_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'services/backup_file_service.dart';
import 'services/connectivity_service.dart';
import 'services/ai_service.dart';
import 'services/speech_service.dart';
import 'views/home/home_view.dart';
import 'views/settings/api_key_view.dart';
import 'views/widgets/clt_logo.dart';

/// Injeção de dependências (Model -> Controller) e tema.
class CltApp extends StatelessWidget {
  const CltApp({super.key, required this.database, this.darkTheme = false});

  final AppDatabase database;

  /// Tema salvo, lido antes do primeiro quadro.
  final bool darkTheme;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Model: dados e serviços
        Provider.value(value: database),
        Provider(create: (_) => CategoryRepository(database)),
        Provider(create: (_) => EntryRepository(database)),
        Provider(create: (_) => RecurrenceRepository(database)),
        Provider(create: (_) => SettingsRepository(database)),
        Provider(create: (_) => SalaryRepository(database)),
        Provider(create: (_) => ReserveRepository(database)),
        Provider(create: (_) => BackupRepository(database)),
        Provider(create: (_) => const BackupFileService()),
        Provider(create: (_) => SpeechService()),
        Provider(create: (_) => AiService()),
        Provider(create: (_) => const ConnectivityService()),
        // Controllers globais
        ChangeNotifierProvider(create: (c) => ThemeController(c.read(), dark: darkTheme)),
        ChangeNotifierProvider(create: (c) => SettingsController(c.read(), c.read())..load()),
        ChangeNotifierProvider(
          create: (c) => HomeController(c.read(), c.read(), c.read(), c.read())..refresh(),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              VoiceController(c.read(), c.read(), c.read(), c.read(), c.read(), c.read()),
        ),
        ChangeNotifierProvider(create: (c) => RecurrencesController(c.read())),
        ChangeNotifierProvider(create: (c) => InvestmentsController(c.read(), c.read())),
        ChangeNotifierProvider(create: (c) => BackupController(c.read(), c.read())),
      ],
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
          // Barras do sistema acompanham o tema. Tocar fora de um campo fecha o teclado
          // em qualquer tela (botões e campos continuam recebendo o próprio toque).
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.overlayFor(Theme.of(context).brightness),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: child!,
            ),
          ),
          home: const _Root(),
        ),
      ),
    );
  }
}

/// Decide a primeira tela e roda o motor de recorrência ao voltar do 2º plano.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HomeController>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    if (!settings.loaded) {
      return const Scaffold(body: Center(child: CltSymbol(size: 64)));
    }
    if (!settings.hasKey && !settings.onboardingDone) {
      return const ApiKeyView(isOnboarding: true);
    }
    return const HomeView();
  }
}
