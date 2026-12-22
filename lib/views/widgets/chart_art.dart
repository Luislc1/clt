import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Arte de fundo do gráfico de categorias: degradê suave, uma cunha diagonal mais
/// escura embaixo à direita e uma rede de pontos ligados (com duas "moedas" douradas).
/// Desenhada em código para acompanhar o tema claro e o escuro sem imagens.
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

  /// Pontos da rede, em fração da largura e da altura. Alguns ficam fora da borda para
  /// as linhas "continuarem" além do cartão.
  static const nodes = <Offset>[
    Offset(1.04, 0.08), // 0
    Offset(0.93, 0.30), // 1
    Offset(0.76, 0.47), // 2
    Offset(0.90, 0.60), // 3
    Offset(1.03, 0.52), // 4
    Offset(0.62, 0.70), // 5
    Offset(0.82, 0.86), // 6
    Offset(0.97, 0.93), // 7
    Offset(0.47, 0.90), // 8
    Offset(0.30, 1.04), // 9
    Offset(0.66, 1.03), // 10
    Offset(0.56, 0.52), // 11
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

  /// Nó em dourado (a moeda da marca), no alto, longe dos ícones; os outros seguem o tema.
  static const goldNodes = {2};

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // As linhas que saem da borda não podem invadir o rodapé do cartão.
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

    // Cunha diagonal: do canto de baixo à esquerda até 28% da altura na direita.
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
