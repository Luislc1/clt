import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/recurrence_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../models/entry_draft.dart';
import '../services/connectivity_service.dart';
import '../services/ai_service.dart';
import '../services/speech_service.dart';

enum VoiceState { idle, listening, processing, ready, error }

/// O que impede de gravar antes mesmo de abrir o microfone.
enum VoicePrecheck { ok, noKey, offline }

/// Gravar -> transcrever -> interpretar com IA -> rascunho (RF-02, RF-11).
class VoiceController extends ChangeNotifier {
  VoiceController(
    this._speech,
    this._ai,
    this._settings,
    this._categories,
    this._connectivity,
    this._recurrences,
  );

  final SpeechService _speech;
  final AiService _ai;
  final SettingsRepository _settings;
  final CategoryRepository _categories;
  final ConnectivityService _connectivity;
  final RecurrenceRepository _recurrences;

  VoiceState state = VoiceState.idle;
  String transcript = '';
  String? errorMessage;

  /// Detalhe técnico do erro da IA (código HTTP e mensagem do provedor), para diagnóstico.
  String? errorDetail;
  EntryDraft? draft;

  /// Erro de configuração: a View deve oferecer a tela da chave.
  bool needsApiKey = false;

  /// Permissão de microfone negada: a View deve oferecer "Abrir ajustes".
  bool needsPermission = false;

  /// true enquanto o usuário segura o botão (modo "segurar para falar").
  bool holding = false;

  /// Quando o microfone abriu ("Ouvindo · 0:06").
  DateTime? listeningSince;

  /// Arrastou o dedo para a esquerda segurando o botão (negativo = esquerda).
  double holdDrag = 0;

  /// Quanto arrastar para a esquerda para cancelar.
  static const cancelDistance = 110.0;

  bool get cancelArmed => holding && holdDrag <= -cancelDistance;

  /// A gravação foi cancelada pela pessoa (X, voltar ou arrastar): a tela fecha.
  bool cancelled = false;

  /// Volume recente, de 0 a 1, do mais antigo ao mais novo (a onda da gravação).
  List<double> get levels => List.unmodifiable(_levels);
  final List<double> _levels = List.filled(levelCount, 0, growable: true);
  static const levelCount = 32;
  double _minLevel = double.infinity;
  double _maxLevel = double.negativeInfinity;

  // Cada gravação tem um número; respostas de uma gravação antiga são ignoradas.
  int _session = 0;
  bool _finishing = false;

  // Soltou o botão antes de a gravação começar (durante a checagem ou o preparo).
  bool _releasedEarly = false;

  static const _noKeyMessage = 'Configure a chave da IA em Ajustes para lançar por voz.';

  /// Sem chave → configurar; sem internet → lançar manualmente (RF-01, RF-11).
  Future<VoicePrecheck> precheck() async {
    _releasedEarly = false;
    if (await _settings.aiConfig() == null) return VoicePrecheck.noKey;
    if (!await _connectivity.isOnline()) return VoicePrecheck.offline;
    return VoicePrecheck.ok;
  }

  Future<void> start({bool hold = false}) async {
    final session = ++_session;
    state = VoiceState.idle;
    errorMessage = null;
    errorDetail = null;
    needsApiKey = false;
    needsPermission = false;
    draft = null;
    transcript = '';
    holding = hold && !_releasedEarly;
    _releasedEarly = false;
    holdDrag = 0;
    cancelled = false;
    listeningSince = null;
    _resetLevels();
    notifyListeners();

    final config = await _settings.aiConfig();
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
        _setError('Permita o uso do microfone nos ajustes do aparelho para lançar por voz.');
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

  /// Volume vindo do reconhecedor. A escala muda entre aparelhos (dB no Android), então
  /// normaliza pelo menor e maior já ouvidos nesta gravação.
  void addLevel(double raw) {
    if (raw.isNaN) return;
    if (raw < _minLevel) _minLevel = raw;
    if (raw > _maxLevel) _maxLevel = raw;
    final span = _maxLevel - _minLevel;
    final v = span < 0.001 ? 0.0 : ((raw - _minLevel) / span).clamp(0.0, 1.0);
    _levels
      ..removeAt(0)
      ..add(v);
    notifyListeners();
  }

  void _resetLevels() {
    _levels.setAll(0, List.filled(levelCount, 0));
    _minLevel = double.infinity;
    _maxLevel = double.negativeInfinity;
  }

  /// Dedo arrastando enquanto segura: mostra "Solte para cancelar" ao passar do limite.
  void setHoldDrag(double dx) {
    if (!holding) return;
    final armed = cancelArmed;
    holdDrag = dx;
    if (armed != cancelArmed) notifyListeners();
  }

  /// Soltou o botão: cancela se arrastou para a esquerda; senão envia para a IA.
  Future<void> releaseHold() async {
    if (cancelArmed) {
      await cancel();
      return;
    }
    await stopAndParse();
  }

  /// Soltou o botão (ou tocou em "Parar e enviar"): para de ouvir e manda o texto para a IA.
  Future<void> stopAndParse() async {
    if (state != VoiceState.listening) {
      // Soltou antes do microfone abrir: a gravação segue no modo "toque para parar".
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
      // Dá um instante para o resultado final chegar.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (session != _session) return;
      await parse();
    } finally {
      _finishing = false;
    }
  }

  /// Também usado no "Tentar de novo", mantendo a transcrição (RF-11).
  Future<void> parse() async {
    final session = _session;
    final text = transcript.trim();
    if (text.isEmpty) {
      _setError('Não ouvi nada. Segure o botão e fale o gasto.');
      return;
    }
    state = VoiceState.processing;
    holding = false;
    errorMessage = null;
    errorDetail = null;
    notifyListeners();

    try {
      final config = await _settings.aiConfig();
      if (config == null) {
        needsApiKey = true;
        _setError(_noKeyMessage);
        return;
      }
      final result = await _ai.parseExpense(
        config,
        transcript: text,
        today: Dates.today(),
        categories: await _categories.all(),
        fixedCosts: [
          for (final r in await _recurrences.active())
            '${r.description} (${r.kind.label.toLowerCase()})',
        ],
      );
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
    _resetLevels();
    notifyListeners();
  }

  Future<void> openSystemSettings() => _speech.openSystemSettings();

  void _onSpeechError(int session, SpeechErrorKind kind) {
    if (session != _session || state != VoiceState.listening) return;
    // Às vezes o reconhecedor reclama depois de já ter entendido algo: aproveita o texto.
    if ((kind == SpeechErrorKind.noMatch || kind == SpeechErrorKind.timeout) &&
        transcript.trim().isNotEmpty) {
      parse();
      return;
    }
    if (kind == SpeechErrorKind.permission) needsPermission = true;
    _setError(switch (kind) {
      SpeechErrorKind.noMatch ||
      SpeechErrorKind.timeout => 'Não ouvi nada. Segure o botão e fale o gasto.',
      SpeechErrorKind.network =>
        'O reconhecimento de voz precisa de internet neste aparelho. Lance manualmente.',
      SpeechErrorKind.permission =>
        'Permita o uso do microfone nos ajustes do aparelho para lançar por voz.',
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
