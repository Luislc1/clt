import 'package:material_ui/material_ui.dart';

class HeroRings extends StatelessWidget {
  const HeroRings({super.key, required this.color, this.child});

  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _RingsPainter(color), child: child);
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final big = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.09;
    canvas.drawCircle(Offset(size.width * 0.98, size.height * 0.42), size.height * 0.62, big);
    final small = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.045;
    canvas.drawCircle(Offset(size.width * 0.86, size.height * 0.22), size.height * 0.17, small);
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.color != color;
}
