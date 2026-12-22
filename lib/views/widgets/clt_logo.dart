import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Símbolo CLT: moeda amarela com aro e cifrão (assets/brand/simbolo.svg).
///
/// Com [color], desenha a versão monocromática em traço (estados vazios, marcas d'água).
class CltSymbol extends StatelessWidget {
  const CltSymbol({super.key, this.size = 28, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'CLT',
    child: CustomPaint(size: Size.square(size), painter: _CoinPainter(color)),
  );
}

/// Símbolo + nome "CLT" (assets/brand/logo.svg).
class CltLogo extends StatelessWidget {
  const CltLogo({super.key, this.height = 28, this.textColor});

  final double height;

  /// Cor das letras. Padrão: texto principal do tema.
  final Color? textColor;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'CLT',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CltSymbol(size: height),
        SizedBox(width: height * 12 / 48),
        CustomPaint(
          size: Size(height * _WordmarkPainter.width / 48, height),
          painter: _WordmarkPainter(textColor ?? context.palette.textPrimary),
        ),
      ],
    ),
  );
}

/// Desenho original em 48x48 (o mesmo do SVG).
class _CoinPainter extends CustomPainter {
  _CoinPainter(this.mono);
  final Color? mono;

  static Path dollarS(double s) => Path()
    ..moveTo(29.5 * s, 18.2 * s)
    ..cubicTo(28.6 * s, 16.4 * s, 26.6 * s, 15.4 * s, 24 * s, 15.4 * s)
    ..cubicTo(20.6 * s, 15.4 * s, 18.6 * s, 17.1 * s, 18.6 * s, 19.5 * s)
    ..cubicTo(18.6 * s, 22.1 * s, 20.9 * s, 23.0 * s, 24 * s, 23.8 * s)
    ..cubicTo(27.3 * s, 24.6 * s, 29.6 * s, 25.6 * s, 29.6 * s, 28.4 * s)
    ..cubicTo(29.6 * s, 31.0 * s, 27.4 * s, 32.6 * s, 24 * s, 32.6 * s)
    ..cubicTo(21.2 * s, 32.6 * s, 19.1 * s, 31.6 * s, 18.2 * s, 29.6 * s);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 48;
    final center = Offset(24 * s, 24 * s);
    final mono = this.mono;

    final glyph = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = mono ?? AppColors.goldDeep;

    if (mono == null) {
      canvas.drawCircle(center, 22 * s, Paint()..color = AppColors.goldDeep); // aro
      canvas.drawCircle(center, 19.6 * s, Paint()..color = AppColors.gold); // face
      // brilho no canto superior esquerdo
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 17.6 * s),
        math.pi * 1.08,
        math.pi * 0.36,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * s
          ..strokeCap = StrokeCap.round
          ..color = AppColors.goldLight,
      );
      canvas.drawCircle(
        center,
        15.6 * s,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * s
          ..color = AppColors.goldDeep,
      );
    } else {
      canvas.drawCircle(
        center,
        20.8 * s,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * s
          ..color = mono,
      );
      canvas.drawCircle(
        center,
        15.6 * s,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * s
          ..color = mono.withValues(alpha: mono.a * 0.6),
      );
    }

    canvas.drawPath(dollarS(s), glyph);
    canvas.drawLine(Offset(24 * s, 12.4 * s), Offset(24 * s, 15.4 * s), glyph);
    canvas.drawLine(Offset(24 * s, 32.6 * s), Offset(24 * s, 35.6 * s), glyph);
  }

  @override
  bool shouldRepaint(_CoinPainter old) => old.mono != mono;
}

/// Letras "CLT" geométricas, em traço (mesmo desenho do logo.svg).
class _WordmarkPainter extends CustomPainter {
  _WordmarkPainter(this.color);
  final Color color;

  static const double width = 87;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.height / 48;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    // C: arco aberto à direita
    canvas.drawArc(
      Rect.fromCircle(center: Offset(16.5 * s, 24 * s), radius: 14 * s),
      math.pi / 4,
      math.pi * 1.5,
      false,
      p,
    );
    // L
    canvas.drawPath(
      Path()
        ..moveTo(38 * s, 10 * s)
        ..lineTo(38 * s, 38 * s)
        ..lineTo(56 * s, 38 * s),
      p,
    );
    // T
    canvas.drawLine(Offset(62 * s, 10 * s), Offset(84 * s, 10 * s), p);
    canvas.drawLine(Offset(73 * s, 10 * s), Offset(73 * s, 38 * s), p);
  }

  @override
  bool shouldRepaint(_WordmarkPainter old) => old.color != color;
}
