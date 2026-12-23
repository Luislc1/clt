import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:clt/features/voice/services/speech_recognizer.dart';

class SpeechToTextRecognizer implements SpeechRecognizer {
  SpeechToTextRecognizer({SpeechToText? speech}) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  String? _localeId;

  void Function(SpeechErrorKind kind)? _onError;
  void Function(bool done)? _onStatus;

  @override
  bool get isListening => _speech.isListening;

  @override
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

    final locales = await _speech.locales();
    final pt = locales.where((l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'pt_br');
    _localeId = pt.isNotEmpty ? pt.first.localeId : (await _speech.systemLocale())?.localeId;
    return SpeechAvailability.ready;
  }

  @override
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

  @override
  Future<void> stop() => _speech.stop();
  @override
  Future<void> cancel() => _speech.cancel();

  @override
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
