import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';

class ChartArt extends StatelessWidget {
  const ChartArt({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: ChartArtPainter(context.palette), child: child);
}

class ChartArtPainter extends CustomPainter {
  ChartArtPainter(this.palette);

  final AppPalette palette;

  static const nodes = <Offset>[
    Offset(1.04, 0.08),
    Offset(0.93, 0.30),
    Offset(0.76, 0.47),
    Offset(0.90, 0.60),
    Offset(1.03, 0.52),
    Offset(0.62, 0.70),
    Offset(0.82, 0.86),
    Offset(0.97, 0.93),
    Offset(0.47, 0.90),
    Offset(0.30, 1.04),
    Offset(0.66, 1.03),
    Offset(0.56, 0.52),
  ];

  static const edges = <(int, int)>[
    (0, 1),
    (1, 2),
    (1, 3),
    (1, 4),
    (2, 3),
    (2, 5),
    (2, 11),
    (3, 4),
    (3, 6),
    (3, 7),
    (5, 6),
    (5, 8),
    (5, 11),
    (6, 7),
    (6, 10),
    (8, 9),
    (8, 10),
    (4, 7),
  ];

  static const goldNodes = {2};

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipRect(rect);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.chartArtTop, palette.chartArtBottom],
        ).createShader(rect),
    );

    final wedge = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, size.height * 0.28)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [palette.chartArtWedge.withValues(alpha: 0), palette.chartArtWedge],
          stops: const [0.15, 0.85],
        ).createShader(rect),
    );

    Offset at(Offset f) => Offset(f.dx * size.width, f.dy * size.height);

    final line = Paint()
      ..color = palette.chartArtLine
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final (a, b) in edges) {
      canvas.drawLine(at(nodes[a]), at(nodes[b]), line);
    }

    final node = Paint()..color = palette.chartArtNode;
    final gold = Paint()..color = AppColors.gold.withValues(alpha: 0.85);
    for (final (i, n) in nodes.indexed) {
      final isGold = goldNodes.contains(i);
      canvas.drawCircle(at(n), isGold ? 3.6 : (i.isEven ? 3.2 : 2.4), isGold ? gold : node);
    }
  }

  @override
  bool shouldRepaint(ChartArtPainter old) =>
      old.palette.chartArtTop != palette.chartArtTop ||
      old.palette.chartArtWedge != palette.chartArtWedge ||
      old.palette.chartArtLine != palette.chartArtLine ||
      old.palette.chartArtNode != palette.chartArtNode;
}
