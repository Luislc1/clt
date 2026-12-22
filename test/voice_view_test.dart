import 'package:clt/controllers/voice_controller.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/data/repositories/category_repository.dart';
import 'package:clt/data/repositories/entry_repository.dart';
import 'package:clt/data/repositories/recurrence_repository.dart';
import 'package:clt/data/repositories/reserve_repository.dart';
import 'package:clt/data/repositories/salary_repository.dart';
import 'package:clt/data/repositories/settings_repository.dart';
import 'package:clt/models/category.dart';
import 'package:clt/models/entry_draft.dart';
import 'package:clt/models/enums.dart';
import 'package:clt/services/ai_service.dart';
import 'package:clt/services/connectivity_service.dart';
import 'package:clt/services/speech_service.dart';
import 'package:clt/views/voice/voice_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _Categories extends Fake implements CategoryRepository {
  @override
  Future<List<EntryCategory>> all({EntryType? kind}) async => const [
    EntryCategory(
      id: 1,
      slug: 'transporte',
      name: 'Transporte',
      kind: EntryType.expense,
      icon: 'directions_car',
    ),
  ];
}

class _Speech extends Fake implements SpeechService {}

class _Ai extends Fake implements AiService {}

class _Settings extends Fake implements SettingsRepository {}

class _Connectivity extends Fake implements ConnectivityService {}

class _Recurrences extends Fake implements RecurrenceRepository {}

class _Entries extends Fake implements EntryRepository {}

class _Salaries extends Fake implements SalaryRepository {}

class _Reserve extends Fake implements ReserveRepository {}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  late List<VoiceResult?> results;

  /// Abre a tela de voz já em "Entendi assim", como depois de a IA responder.
  Future<void> openUnderstood(WidgetTester tester) async {
    results = [];
    final categories = _Categories();
    final voice =
        VoiceController(_Speech(), _Ai(), _Settings(), categories, _Connectivity(), _Recurrences())
          ..state = VoiceState.ready
          ..transcript = 'Gastei 45 no posto hoje'
          ..draft = EntryDraft(
            amountCents: 4500,
            description: 'Combustível',
            categorySlug: 'transporte',
            source: EntrySource.voice,
            transcript: 'Gastei 45 no posto hoje',
          );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<VoiceController>.value(value: voice),
          Provider<CategoryRepository>.value(value: categories),
          Provider<EntryRepository>.value(value: _Entries()),
          Provider<RecurrenceRepository>.value(value: _Recurrences()),
          Provider<SalaryRepository>.value(value: _Salaries()),
          Provider<ReserveRepository>.value(value: _Reserve()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async => results.add(await VoiceView.open(context)),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Entendi assim'), findsOneWidget);
    expect(find.text('“Gastei 45 no posto hoje”'), findsOneWidget);
  }

  void expectClosedWithoutSaving() {
    expect(find.text('Entendi assim'), findsNothing);
    expect(results, [null]);
  }

  testWidgets('"Entendi assim": o X fecha sem lançar', (tester) async {
    await openUnderstood(tester);

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    expectClosedWithoutSaving();
  });

  testWidgets('"Entendi assim": arrastar o topo do card para baixo fecha', (tester) async {
    await openUnderstood(tester);

    await tester.drag(find.text('Entendi assim'), const Offset(0, 300));
    await tester.pumpAndSettle();

    expectClosedWithoutSaving();
  });

  testWidgets('"Entendi assim": soltar rápido para baixo fecha mesmo arrastando pouco', (
    tester,
  ) async {
    await openUnderstood(tester);

    await tester.fling(find.text('Entendi assim'), const Offset(0, 60), 1500);
    await tester.pumpAndSettle();

    expectClosedWithoutSaving();
  });

  testWidgets('"Entendi assim": arrastar pouco devolve o card ao lugar', (tester) async {
    await openUnderstood(tester);
    final top = tester.getTopLeft(find.text('Entendi assim')).dy;

    await tester.drag(find.text('Entendi assim'), const Offset(0, 50));
    await tester.pumpAndSettle();

    expect(find.text('Entendi assim'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Entendi assim')).dy, top);
    expect(results, isEmpty);
  });
}
