enum SpeechAvailability { ready, permissionDenied, unavailable }

enum SpeechErrorKind { noMatch, timeout, network, permission, busy, other }

abstract interface class SpeechRecognizer {
  bool get isListening;

  Future<SpeechAvailability> init({
    void Function(SpeechErrorKind kind)? onError,
    void Function(bool done)? onStatus,
  });

  Future<void> start({
    required void Function(String text, bool isFinal) onText,
    void Function(double level)? onLevel,
  });

  Future<void> stop();

  Future<void> cancel();

  Future<bool> openSystemSettings();
}
