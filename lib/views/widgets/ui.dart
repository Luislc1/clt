import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Peças pequenas do mídia kit v2, usadas em várias telas.

/// Cartão branco (no claro) ou de piano (no escuro): raio 28, borda fina.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 22,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(radius);
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.cardTop, p.cardBottom],
          ),
          border: Border.all(color: p.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: r,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Rótulo de seção em caixa alta ("HOJE", "CATEGORIA"), com algo à direita.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(text.toUpperCase(), style: context.text.label, semanticsLabel: text),
      ),
      ?trailing,
    ],
  );
}

/// Link dourado à direita de um título ("Ver todos", "Corrigir o total").
class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Text(
          text,
          style: AppText.bodyM.copyWith(
            color: context.palette.accentText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

/// Botão redondo com ícone ("+" da tela inicial, "X" de fechar).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  /// true: fundo cinza claro sem borda (fechar). false: branco com borda ("+").
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? p.surfaceRaised : p.surface,
        shape: CircleBorder(side: filled ? BorderSide.none : BorderSide(color: p.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: size * 0.46, color: p.textPrimary, semanticLabel: tooltip),
          ),
        ),
      ),
    );
  }
}

/// Topo das telas internas: voltar e o título grande ("Custos fixos").
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Voltar',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            title,
            style: context.text.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Quadrado arredondado com um ícone (categorias, custos fixos, reserva).
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = 42,
    this.border,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(size * 0.32),
      border: border == null ? null : Border.all(color: border!),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: size * 0.48, color: foreground),
  );
}

/// Pílula pequena de estado ("✓ Tudo preenchido", "Meta batida").
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: foreground), const SizedBox(width: 5)],
        Flexible(
          child: Text(
            text,
            style: AppText.bodyS.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              height: 1.2,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

/// Duas opções lado a lado numa trilha cinza, a escolhida em tinta ("Gastei | Recebi").
class PillSegmented<T> extends StatelessWidget {
  const PillSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.track,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Fundo do trilho; padrão `surfaceRaised` (para usar sobre `surface`).
  final Color? track;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: track ?? p.surfaceRaised,
        borderRadius: BorderRadius.circular(99),
        border: track == null ? null : Border.all(color: p.border),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: value == selected ? p.ink : Colors.transparent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: AppText.bodyM.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: value == selected ? p.onInk : p.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Caixa de dica com borda tracejada ("Para adicionar, fale: …").
class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, this.radius = 20});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedRRectPainter(context.palette.border, radius, context.palette.surface),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter(this.color, this.radius, this.fill);
  final Color color;
  final double radius;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(0.75);
    canvas.drawRRect(rrect, Paint()..color = fill);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 5, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color || old.radius != radius || old.fill != fill;
}

/// Anéis decorativos dos cartões de destaque (saldo, custos fixos, reserva).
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

/// Barra de progresso fina e arredondada, em qualquer cor.
class ThinProgress extends StatelessWidget {
  const ThinProgress({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    this.height = 8,
    this.semanticsLabel,
  });

  final double value;
  final Color color;
  final Color track;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    value: '${(value.clamp(0, 1) * 100).round()}%',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1).toDouble(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Meses cobertos pela reserva: 0 → "0 mês", 1 → "1 mês", 8,4 → "8,4 meses".
String monthsLabel(double m) {
  final rounded = (m * 10).floor() / 10;
  final text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1).replaceAll('.', ',');
  return '$text ${rounded >= 2 || rounded == 0 ? 'meses' : 'mês'}';
}

/// Saudação pela hora do dia.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Bom dia';
  if (h >= 12 && h < 18) return 'Boa tarde';
  return 'Boa noite';
}

/// Caixa de aviso com ícone (parcelas, assinatura, salário).
class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.icon, required this.child, this.iconColor});

  final IconData icon;
  final Widget child;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      decoration: BoxDecoration(color: p.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconColor ?? p.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: DefaultTextStyle.merge(
              style: context.text.bodyM.copyWith(color: p.textSecondary),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// O cartão escuro "Também dá para falar", com exemplos de frases.
class VoiceExamplesCard extends StatelessWidget {
  const VoiceExamplesCard({super.key, required this.title, required this.examples});

  final String title;
  final List<String> examples;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.night,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border.withValues(alpha: p.night == AppColors.ink ? 0 : 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
            child: Icon(Icons.mic_none_rounded, color: p.onAccent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.h3.copyWith(color: p.onNight, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                for (final e in examples)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '“$e”',
                      style: AppText.bodyM.copyWith(color: p.onNight.withValues(alpha: 0.82)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
