import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';

class Waveform extends StatefulWidget {
  const Waveform({super.key, required this.levels});
  final List<double> levels;

  @override
  State<Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<Waveform> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 64,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(painter: _WavePainter(widget.levels, _c.value)),
      ),
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.levels, this.t);
  final List<double> levels;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = levels.length;
    const barWidth = 3.5;
    final gap = (size.width * 0.66 - n * barWidth) / (n - 1);
    final left = (size.width - (n * barWidth + (n - 1) * gap)) / 2;
    final mid = size.height / 2;
    for (var i = 0; i < n; i++) {
      final idle = 0.16 + 0.12 * math.sin(t * 2 * math.pi + i * 0.55);
      final shape = 0.55 + 0.45 * math.sin(math.pi * (i + 0.5) / n);
      final level = math.max(idle, levels[i] * shape);
      final h = math.max(10.0, level * size.height);
      final paint = Paint()
        ..color = AppColors.gold.withValues(alpha: levels[i] > 0.05 ? 1 : 0.45)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = barWidth;
      final x = left + i * (barWidth + gap) + barWidth / 2;
      canvas.drawLine(Offset(x, mid - h / 2 + 3), Offset(x, mid + h / 2 - 3), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.t != t || old.levels != levels;
}
