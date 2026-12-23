import 'package:clt/features/voice/controllers/audio_level_meter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AudioLevelMeter', () {
    test('normaliza os níveis entre o menor e o maior já ouvidos', () {
      // Arrange
      final meter = AudioLevelMeter(length: 3);

      // Act
      for (final raw in [-2.0, 10.0, 4.0]) {
        meter.add(raw);
      }

      // Assert
      expect(meter.levels, [0, 1, 0.5]);
    });

    test('ignora leitura inválida', () {
      // Arrange
      final meter = AudioLevelMeter(length: 3);

      // Act
      final accepted = meter.add(double.nan);

      // Assert
      expect(accepted, isFalse);
      expect(meter.levels, [0, 0, 0]);
    });

    test('mantém sempre o mesmo número de barras', () {
      // Arrange
      final meter = AudioLevelMeter(length: 4);

      // Act
      for (var i = 0; i < 10; i++) {
        meter.add(i.toDouble());
      }

      // Assert
      expect(meter.levels, hasLength(4));
    });

    test('reiniciar zera as barras', () {
      // Arrange
      final meter = AudioLevelMeter(length: 2)
        ..add(1)
        ..add(5);

      // Act
      meter.reset();

      // Assert
      expect(meter.levels, [0, 0]);
    });
  });
}
