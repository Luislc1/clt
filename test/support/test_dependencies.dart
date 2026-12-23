import 'package:clt/app/app_dependencies.dart';
import 'package:clt/core/events/data_changes.dart';
import 'package:clt/core/network/connectivity_checker.dart';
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
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/services/ai_key_tester.dart';
import 'package:clt/features/assistant/services/expense_interpreter.dart';
import 'package:clt/features/backup/data/backup_file_store.dart';
import 'package:clt/features/backup/data/backup_repository.dart';
import 'package:clt/features/categories/data/category_repository.dart';
import 'package:clt/features/entries/data/entry_repository.dart';
import 'package:clt/features/entries/services/draft_saver.dart';
import 'package:clt/features/home/data/month_report_repository.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/salary/data/salary_repository.dart';
import 'package:clt/features/settings/data/key_value_profile_repository.dart';
import 'package:clt/features/settings/data/key_value_theme_repository.dart';
import 'package:clt/features/settings/data/profile_repository.dart';
import 'package:clt/features/settings/data/theme_repository.dart';
import 'package:clt/features/voice/services/speech_recognizer.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'fakes/fake_backup_file_store.dart';
import 'fakes/fake_backup_repository.dart';
import 'fakes/fake_category_repository.dart';
import 'fakes/fake_connectivity_checker.dart';
import 'fakes/fake_entry_repository.dart';
import 'fakes/fake_expense_interpreter.dart';
import 'fakes/fake_key_tester.dart';
import 'fakes/fake_month_report_repository.dart';
import 'fakes/fake_recurrence_repository.dart';
import 'fakes/fake_reserve_repository.dart';
import 'fakes/fake_salary_repository.dart';
import 'fakes/fake_speech_recognizer.dart';
import 'fakes/in_memory_key_value_store.dart';
import 'fakes/in_memory_secret_store.dart';

class TestDependencies {
  final store = InMemoryKeyValueStore();
  final secrets = InMemorySecretStore();
  final changes = DataChanges();
  final categories = const FakeCategoryRepository();
  final entries = FakeEntryRepository();
  final reports = FakeMonthReportRepository();
  final recurrences = FakeRecurrenceRepository();
  final reserve = FakeReserveRepository();
  final salaries = FakeSalaryRepository();
  final speech = FakeSpeechRecognizer();
  final interpreter = FakeExpenseInterpreter();
  final keyTester = FakeKeyTester();
  final connectivity = FakeConnectivityChecker();
  final backups = FakeBackupRepository();
  final backupFiles = FakeBackupFileStore();

  late final aiSettings = KeyValueAiSettingsRepository(store);
  late final apiKeys = SecureApiKeyRepository(secrets);
  late final prompts = KeyValuePromptRepository(store);
  late final onboarding = KeyValueOnboardingRepository(store);
  late final theme = KeyValueThemeRepository(store);
  late final profile = KeyValueProfileRepository(store);

  Future<void> saveApiKey([AiProvider provider = AiProvider.gemini]) =>
      apiKeys.save(provider, 'chave-de-teste-1234');

  DraftSaver get saver => AppDependencies.draftSaver(
    entries: entries,
    recurrences: recurrences,
    reserve: reserve,
    salaries: salaries,
    changes: changes,
  );

  List<SingleChildWidget> services() => [
    Provider<DataChangeNotifier>.value(value: changes),
    Provider<DataChangeSource>.value(value: changes),
    Provider<CategoryRepository>.value(value: categories),
    Provider<EntryRepository>.value(value: entries),
    Provider<MonthReportRepository>.value(value: reports),
    Provider<RecurrenceRepository>.value(value: recurrences),
    Provider<RecurrenceReader>.value(value: recurrences),
    Provider<ReserveRepository>.value(value: reserve),
    Provider<ReserveReader>.value(value: reserve),
    Provider<SalaryRepository>.value(value: salaries),
    Provider<AiSettingsRepository>.value(value: aiSettings),
    Provider<ApiKeyRepository>.value(value: apiKeys),
    Provider<PromptRepository>.value(value: prompts),
    Provider<OnboardingRepository>.value(value: onboarding),
    Provider<AiConfigReader>.value(value: StoredAiConfigReader(aiSettings, apiKeys, prompts)),
    Provider<ThemeRepository>.value(value: theme),
    Provider<ProfileRepository>.value(value: profile),
    Provider<ExpenseInterpreter>.value(value: interpreter),
    Provider<AiKeyTester>.value(value: keyTester),
    Provider<SpeechRecognizer>.value(value: speech),
    Provider<ConnectivityChecker>.value(value: connectivity),
    Provider<BackupRepository>.value(value: backups),
    Provider<BackupFileStore>.value(value: backupFiles),
    Provider<DraftSaver>.value(value: saver),
  ];

  List<SingleChildWidget> providers({bool darkTheme = false}) => [
    ...services(),
    ...AppDependencies.controllers(darkTheme: darkTheme),
  ];
}
