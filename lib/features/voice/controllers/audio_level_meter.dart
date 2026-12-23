class AudioLevelMeter {
  AudioLevelMeter({this.length = 32}) : _levels = List.filled(length, 0, growable: true);

  final int length;
  final List<double> _levels;
  double _min = double.infinity;
  double _max = double.negativeInfinity;

  List<double> get levels => List.unmodifiable(_levels);

  bool add(double raw) {
    if (raw.isNaN) return false;
    if (raw < _min) _min = raw;
    if (raw > _max) _max = raw;
    final span = _max - _min;
    final level = span < 0.001 ? 0.0 : ((raw - _min) / span).clamp(0.0, 1.0);
    _levels
      ..removeAt(0)
      ..add(level);
    return true;
  }

  void reset() {
    _levels.setAll(0, List.filled(length, 0));
    _min = double.infinity;
    _max = double.negativeInfinity;
  }
}
