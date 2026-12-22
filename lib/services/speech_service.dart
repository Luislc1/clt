import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Resultado da preparação do microfone.
enum SpeechAvailability { ready, permissionDenied, unavailable }

/// Erros do reconhecedor traduzidos para a interface (nada em inglês para o usuário).
enum SpeechErrorKind { noMatch, timeout, network, permission, busy, other }

/// Transcrição no aparelho com `speech_to_text` (RF-02). O áudio não é salvo nem enviado.
///
/// A permissão de microfone (e de reconhecimento de fala no iOS) é pedida pelo próprio
/// `speech_to_text` ao inicializar; o `permission_handler` só abre os ajustes do aparelho.
class SpeechService {
  SpeechService({SpeechToText? speech}) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String? _localeId;

  // O speech_to_text só registra callbacks na 1ª inicialização; por isso encaminhamos.
  void Function(SpeechErrorKind kind)? _onError;
  void Function(bool done)? _onStatus;

  bool get isListening => _speech.isListening;

  /// Prepara o reconhecedor. Chame antes de cada gravação para atualizar os callbacks.
  /// [onStatus] recebe `true` quando o reconhecedor terminou sozinho (silêncio ou tempo).
  Future<SpeechAvailability> init({
    void Function(SpeechErrorKind kind)? onError,
    void Function(bool done)? onStatus,
  }) async {
    _onError = onError;
    _onStatus = onStatus;
    if (_initialized) return SpeechAvailability.ready;

    final ok = await _speech.initialize(
      onError: (SpeechRecognitionError e) => _onError?.call(_mapError(e.errorMsg)),
      onStatus: (status) => _onStatus?.call(status == SpeechToText.doneStatus),
    );
    if (!ok) {
      final granted = await _speech.hasPermission;
      return granted ? SpeechAvailability.unavailable : SpeechAvailability.permissionDenied;
    }
    _initialized = true;

    // Prefere pt-BR; cai para o idioma do sistema se não houver.
    final locales = await _speech.locales();
    final pt = locales.where((l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'pt_br');
    _localeId = pt.isNotEmpty ? pt.first.localeId : (await _speech.systemLocale())?.localeId;
    return SpeechAvailability.ready;
  }

  /// Começa a ouvir. `onText` recebe a transcrição parcial e a final; `onLevel`, o volume
  /// (escala do aparelho, só para desenhar a onda).
  Future<void> start({
    required void Function(String text, bool isFinal) onText,
    void Function(double level)? onLevel,
  }) async {
    await _speech.listen(
      onResult: (SpeechRecognitionResult r) => onText(r.recognizedWords, r.finalResult),
      onSoundLevelChange: onLevel == null ? null : (level) => onLevel(level),
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        listenMode: ListenMode.dictation,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stop() => _speech.stop();
  Future<void> cancel() => _speech.cancel();

  /// Abre os ajustes do app no sistema (permissão negada de vez).
  Future<bool> openSystemSettings() => openAppSettings();

  static SpeechErrorKind _mapError(String code) => switch (code) {
    'error_no_match' => SpeechErrorKind.noMatch,
    'error_speech_timeout' => SpeechErrorKind.timeout,
    'error_network' || 'error_network_timeout' || 'error_server' => SpeechErrorKind.network,
    'error_permission' || 'error_insufficient_permissions' => SpeechErrorKind.permission,
    'error_busy' || 'error_recognizer_busy' => SpeechErrorKind.busy,
    _ => SpeechErrorKind.other,
  };
}
