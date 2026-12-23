import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:clt/core/database/app_database.dart';
import 'package:clt/core/database/database_seeder.dart';
import 'package:clt/core/events/data_changes.dart';
import 'package:clt/core/network/connectivity_checker.dart';
import 'package:clt/core/network/dns_connectivity_checker.dart';
import 'package:clt/core/storage/secure_secret_store.dart';
import 'package:clt/core/storage/sqlite_key_value_store.dart';
import 'package:clt/features/assistant/controllers/ai_settings_controller.dart';
import 'package:clt/features/assistant/controllers/prompt_controller.dart';
import 'package:clt/features/assistant/data/ai_config_reader.dart';
import 'package:clt/features/assistant/data/ai_settings_repository.dart';
import 'package:clt/features/assistant/data/api_key_repository.dart';
import 'package:clt/features/assistant/data/key_value_ai_settings_repository.dart';
import 'package:clt/features/assistant/data/key_value_onboarding_repository.dart';
import 'package:clt/features/assistant/data/key_value_prompt_repository.dart';
import 'package:clt/features/assistant/data/onboarding_repository.dart';
import 'package:clt/features/assistant/data/prompt_repository.dart';
import 'package:clt/features/assistant/data/secure_api_key_repository.dart';
import 'package:clt/features/assistant/data/stored_ai_config_reader.dart';
import 'package:clt/features/assistant/services/ai_key_tester.dart';
import 'package:clt/features/assistant/services/ai_service.dart';
import 'package:clt/features/assistant/services/anthropic_client.dart';
import 'package:clt/features/assistant/services/expense_interpreter.dart';
import 'package:clt/features/assistant/services/gemini_client.dart';
import 'package:clt/features/assistant/services/openai_client.dart';
import 'package:clt/features/backup/controllers/backup_controller.dart';
import 'package:clt/features/backup/data/backup_file_store.dart';
import 'package:clt/features/backup/data/backup_repository.dart';
import 'package:clt/features/backup/data/file_picker_backup_file_store.dart';
import 'package:clt/features/backup/data/sqlite_backup_repository.dart';
import 'package:clt/features/categories/data/category_repository.dart';
import 'package:clt/features/categories/data/category_seeder.dart';
import 'package:clt/features/categories/data/sqlite_category_repository.dart';
import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/data/sqlite_entry_repository.dart';
import 'package:clt/features/entries/services/draft_saver.dart';
import 'package:clt/features/entries/services/entry_update_strategy.dart';
import 'package:clt/features/entries/services/single_entry_strategy.dart';
import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/features/home/data/month_report_repository.dart';
import 'package:clt/features/home/data/sqlite_month_report_repository.dart';
import 'package:clt/features/investments/controllers/investments_controller.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/investments/data/sqlite_reserve_repository.dart';
import 'package:clt/features/investments/services/reserve_move_strategy.dart';
import 'package:clt/features/recurrences/controllers/recurrences_controller.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/data/sqlite_recurrence_repository.dart';
import 'package:clt/features/recurrences/services/cancel_fixed_cost_strategy.dart';
import 'package:clt/features/recurrences/services/recurring_entry_strategy.dart';
import 'package:clt/features/salary/data/salary_repository.dart';
import 'package:clt/features/salary/data/sqlite_salary_repository.dart';
import 'package:clt/features/salary/services/salary_entry_strategy.dart';
import 'package:clt/features/settings/controllers/profile_controller.dart';
import 'package:clt/features/settings/controllers/theme_controller.dart';
import 'package:clt/features/settings/data/key_value_profile_repository.dart';
import 'package:clt/features/settings/data/key_value_theme_repository.dart';
import 'package:clt/features/settings/data/profile_repository.dart';
import 'package:clt/features/settings/data/theme_repository.dart';
import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/features/voice/services/speech_recognizer.dart';
import 'package:clt/features/voice/services/speech_to_text_recognizer.dart';

abstract final class AppDependencies {
  static const List<DatabaseSeeder> seeders = [CategorySeeder()];

  static const Set<String> deviceOnlySettings = {KeyValueOnboardingRepository.key};

  static DraftSaver draftSaver({
    required EntryRepository entries,
    required RecurrenceRepository recurrences,
    required ReserveRepository reserve,
    required SalaryRepository salaries,
    required DataChangeNotifier changes,
  }) => DraftSaver([
    CancelFixedCostStrategy(recurrences),
    ReserveMoveStrategy(reserve),
    SalaryEntryStrategy(salaries),
    EntryUpdateStrategy(entries),
    RecurringEntryStrategy(recurrences),
    SingleEntryStrategy(entries),
  ], changes);

  static List<SingleChildWidget> providers(AppDatabase database, {required bool darkTheme}) => [
    ...services(database),
    ...controllers(darkTheme: darkTheme),
  ];

  static List<SingleChildWidget> services(AppDatabase database) {
    final store = SqliteKeyValueStore(database);
    const secrets = SecureSecretStore();
    final ai = AiService([GeminiClient(), OpenAiClient(), AnthropicClient()]);
    final aiSettings = KeyValueAiSettingsRepository(store);
    const apiKeys = SecureApiKeyRepository(secrets);
    final prompts = KeyValuePromptRepository(store);
    final entries = SqliteEntryRepository(database);
    final recurrences = SqliteRecurrenceRepository(database);
    final reserve = SqliteReserveRepository(database);
    final salaries = SqliteSalaryRepository(database);
    final changes = DataChanges();

    return [
      Provider.value(value: database),
      Provider<DataChangeNotifier>.value(value: changes),
      Provider<DataChangeSource>.value(value: changes),
      Provider<CategoryRepository>(create: (_) => SqliteCategoryRepository(database)),
      Provider<EntryRepository>.value(value: entries),
      Provider<MonthReportRepository>(create: (_) => SqliteMonthReportRepository(database)),
      Provider<RecurrenceRepository>.value(value: recurrences),
      Provider<RecurrenceReader>.value(value: recurrences),
      Provider<ReserveRepository>.value(value: reserve),
      Provider<ReserveReader>.value(value: reserve),
      Provider<SalaryRepository>.value(value: salaries),
      Provider<AiSettingsRepository>.value(value: aiSettings),
      Provider<ApiKeyRepository>.value(value: apiKeys),
      Provider<PromptRepository>.value(value: prompts),
      Provider<OnboardingRepository>(create: (_) => KeyValueOnboardingRepository(store)),
      Provider<AiConfigReader>(create: (_) => StoredAiConfigReader(aiSettings, apiKeys, prompts)),
      Provider<ThemeRepository>(create: (_) => KeyValueThemeRepository(store)),
      Provider<ProfileRepository>(create: (_) => KeyValueProfileRepository(store)),
      Provider<ExpenseInterpreter>.value(value: ai),
      Provider<AiKeyTester>.value(value: ai),
      Provider<SpeechRecognizer>(create: (_) => SpeechToTextRecognizer()),
      Provider<ConnectivityChecker>(create: (_) => const DnsConnectivityChecker()),
      Provider<BackupRepository>(
        create: (_) => SqliteBackupRepository(
          database,
          deviceOnlySettings: deviceOnlySettings,
          seeders: seeders,
        ),
      ),
      Provider<BackupFileStore>(create: (_) => const FilePickerBackupFileStore()),
      Provider<DraftSaver>(
        create: (_) => draftSaver(
          entries: entries,
          recurrences: recurrences,
          reserve: reserve,
          salaries: salaries,
          changes: changes,
        ),
      ),
    ];
  }

  static List<SingleChildWidget> controllers({bool darkTheme = false}) => [
    ChangeNotifierProvider(create: (c) => ThemeController(c.read(), dark: darkTheme)),
    ChangeNotifierProvider(create: (c) => ProfileController(c.read())..load()),
    ChangeNotifierProvider(create: (c) => PromptController(c.read())..load()),
    ChangeNotifierProvider(
      create: (c) => AiSettingsController(c.read(), c.read(), c.read(), c.read())..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => HomeController(
        entries: c.read(),
        reports: c.read(),
        recurrences: c.read(),
        salaries: c.read(),
        reserve: c.read(),
        changes: c.read(),
      )..refresh(),
    ),
    ChangeNotifierProvider(
      create: (c) => VoiceController(
        speech: c.read(),
        interpreter: c.read(),
        config: c.read(),
        categories: c.read(),
        connectivity: c.read(),
        recurrences: c.read(),
      ),
    ),
    ChangeNotifierProvider(create: (c) => RecurrencesController(c.read(), c.read())),
    ChangeNotifierProvider(create: (c) => InvestmentsController(c.read(), c.read(), c.read())),
    ChangeNotifierProvider(create: (c) => BackupController(c.read(), c.read(), c.read())),
  ];
}
