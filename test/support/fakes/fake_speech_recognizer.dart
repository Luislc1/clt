import 'package:clt/features/voice/services/speech_recognizer.dart';

class FakeSpeechRecognizer implements SpeechRecognizer {
  SpeechAvailability availability = SpeechAvailability.ready;
  void Function(SpeechErrorKind kind)? _onError;
  void Function(bool done)? _onStatus;
  void Function(String text, bool isFinal)? _onText;
  void Function(double level)? _onLevel;
  bool _listening = false;
  int cancelled = 0;
  int settingsOpened = 0;

  @override
  bool get isListening => _listening;

  void hear(String text, {bool isFinal = false}) => _onText?.call(text, isFinal);

  void level(double value) => _onLevel?.call(value);

  void fail(SpeechErrorKind kind) => _onError?.call(kind);

  void finish() => _onStatus?.call(true);

  @override
  Future<SpeechAvailability> init({
    void Function(SpeechErrorKind kind)? onError,
    void Function(bool done)? onStatus,
  }) async {
    _onError = onError;
    _onStatus = onStatus;
    return availability;
  }

  @override
  Future<void> start({
    required void Function(String text, bool isFinal) onText,
    void Function(double level)? onLevel,
  }) async {
    _onText = onText;
    _onLevel = onLevel;
    _listening = true;
  }

  @override
  Future<void> stop() async => _listening = false;

  @override
  Future<void> cancel() async {
    _listening = false;
    cancelled++;
  }

  @override
  Future<bool> openSystemSettings() async {
    settingsOpened++;
    return true;
  }
}
