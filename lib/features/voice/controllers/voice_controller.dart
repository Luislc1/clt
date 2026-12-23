import 'package:flutter/foundation.dart';

import 'package:clt/core/network/connectivity_checker.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/assistant/data/ai_config_reader.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/expense_interpreter.dart';
import 'package:clt/features/categories/data/category_repository.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/voice/controllers/audio_level_meter.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';
import 'package:clt/features/voice/services/speech_recognizer.dart';

class VoiceController extends ChangeNotifier {
  VoiceController({
    required this._speech,
    required this._interpreter,
    required this._config,
    required this._categories,
    required this._connectivity,
    required this._recurrences,
    AudioLevelMeter? meter,
  }) : _meter = meter ?? AudioLevelMeter();

  final SpeechRecognizer _speech;
  final ExpenseInterpreter _interpreter;
  final AiConfigReader _config;
  final CategoryRepository _categories;
  final ConnectivityChecker _connectivity;
  final RecurrenceReader _recurrences;
  final AudioLevelMeter _meter;

  static const cancelDistance = 110.0;
  static const _finalResultDelay = Duration(milliseconds: 350);
  static const _noKeyMessage = 'Configure a chave da IA em Ajustes para lançar por voz.';
  static const _nothingHeard = 'Não ouvi nada. Segure o botão e fale o gasto.';
  static const _micPermission =
      'Permita o uso do microfone nos ajustes do aparelho para lançar por voz.';

  VoiceState state = VoiceState.idle;
  String transcript = '';
  String? errorMessage;
  String? errorDetail;
  EntryDraft? draft;
  bool needsApiKey = false;
  bool needsPermission = false;
  bool holding = false;
  DateTime? listeningSince;
  double holdDrag = 0;
  bool cancelled = false;
  bool flowOpen = false;

  int _session = 0;
  bool _finishing = false;
  bool _releasedEarly = false;

  bool get cancelArmed => holding && holdDrag <= -cancelDistance;

  List<double> get levels => _meter.levels;

  Future<VoicePrecheck> precheck() async {
    _releasedEarly = false;
    if (await _config.read() == null) return VoicePrecheck.noKey;
    if (!await _connectivity.isOnline()) return VoicePrecheck.offline;
    return VoicePrecheck.ok;
  }

  Future<void> start({bool hold = false}) async {
    final session = ++_session;
    _clear();
    holding = hold && !_releasedEarly;
    _releasedEarly = false;
    notifyListeners();

    final config = await _config.read();
    if (session != _session) return;
    if (config == null) {
      needsApiKey = true;
      _setError(_noKeyMessage);
      return;
    }

    final availability = await _speech.init(
      onError: (kind) => _onSpeechError(session, kind),
      onStatus: (done) {
        if (done && session == _session && state == VoiceState.listening) stopAndParse();
      },
    );
    if (session != _session) return;
    switch (availability) {
      case SpeechAvailability.permissionDenied:
        needsPermission = true;
        _setError(_micPermission);
        return;
      case SpeechAvailability.unavailable:
        _setError('Reconhecimento de voz indisponível neste aparelho. Lance manualmente.');
        return;
      case SpeechAvailability.ready:
        break;
    }

    state = VoiceState.listening;
    listeningSince = DateTime.now();
    notifyListeners();
    await _speech.start(
      onText: (text, _) {
        if (session != _session || state != VoiceState.listening) return;
        transcript = text;
        notifyListeners();
      },
      onLevel: (level) {
        if (session != _session || state != VoiceState.listening) return;
        addLevel(level);
      },
    );
  }

  void addLevel(double raw) {
    if (_meter.add(raw)) notifyListeners();
  }

  void setHoldDrag(double dx) {
    if (!holding) return;
    final armed = cancelArmed;
    holdDrag = dx;
    if (armed != cancelArmed) notifyListeners();
  }

  Future<void> releaseHold() => cancelArmed ? cancel() : stopAndParse();

  Future<void> stopAndParse() async {
    if (state != VoiceState.listening) {
      _releasedEarly = true;
      if (holding) {
        holding = false;
        notifyListeners();
      }
      return;
    }
    if (_finishing) return;
    _finishing = true;
    final session = _session;
    try {
      await _speech.stop();
      await Future<void>.delayed(_finalResultDelay);
      if (session != _session) return;
      await parse();
    } finally {
      _finishing = false;
    }
  }

  Future<void> parse() async {
    final session = _session;
    final text = transcript.trim();
    if (text.isEmpty) {
      _setError(_nothingHeard);
      return;
    }
    state = VoiceState.processing;
    holding = false;
    errorMessage = null;
    errorDetail = null;
    notifyListeners();

    try {
      final config = await _config.read();
      if (config == null) {
        needsApiKey = true;
        _setError(_noKeyMessage);
        return;
      }
      final result = await _interpreter.parseExpense(config, await _requestFor(text));
      if (session != _session) return;
      draft = result;
      state = VoiceState.ready;
      notifyListeners();
    } on AiException catch (e) {
      if (session != _session) return;
      needsApiKey = e.needsNewKey;
      _setError(e.userMessage, detail: e.detail);
    } catch (e) {
      if (session != _session) return;
      _setError(
        'Algo deu errado ao interpretar a fala. Tente de novo ou lance manualmente.',
        detail: e.runtimeType.toString(),
      );
    }
  }

  Future<void> cancel() async {
    _session++;
    if (_speech.isListening) await _speech.cancel();
    reset();
    cancelled = true;
    notifyListeners();
  }

  void reset() {
    _session++;
    _clear();
    notifyListeners();
  }

  Future<void> openSystemSettings() => _speech.openSystemSettings();

  Future<ExpenseRequest> _requestFor(String text) async => ExpenseRequest(
    transcript: text,
    today: Dates.today(),
    categories: await _categories.all(),
    fixedCosts: [
      for (final r in await _recurrences.active())
        '${r.description} (${r.kind.label.toLowerCase()})',
    ],
  );

  void _clear() {
    state = VoiceState.idle;
    transcript = '';
    errorMessage = null;
    errorDetail = null;
    draft = null;
    needsApiKey = false;
    needsPermission = false;
    holding = false;
    holdDrag = 0;
    cancelled = false;
    listeningSince = null;
    _meter.reset();
  }

  void _onSpeechError(int session, SpeechErrorKind kind) {
    if (session != _session || state != VoiceState.listening) return;
    final heardSomething = transcript.trim().isNotEmpty;
    if ((kind == SpeechErrorKind.noMatch || kind == SpeechErrorKind.timeout) && heardSomething) {
      parse();
      return;
    }
    if (kind == SpeechErrorKind.permission) needsPermission = true;
    _setError(switch (kind) {
      SpeechErrorKind.noMatch || SpeechErrorKind.timeout => _nothingHeard,
      SpeechErrorKind.network =>
        'O reconhecimento de voz precisa de internet neste aparelho. Lance manualmente.',
      SpeechErrorKind.permission => _micPermission,
      SpeechErrorKind.busy => 'O microfone está ocupado. Tente de novo em instantes.',
      SpeechErrorKind.other => 'Falha no reconhecimento de voz. Tente de novo.',
    });
  }

  void _setError(String message, {String? detail}) {
    state = VoiceState.error;
    holding = false;
    errorMessage = message;
    errorDetail = detail;
    notifyListeners();
  }
}
