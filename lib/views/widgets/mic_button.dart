import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Estados do botão de voz (mídia kit v2): parado na cor da marca, vermelho só gravando,
/// tinta com três pontos enquanto a IA entende.
enum MicState { idle, recording, understanding }

/// Botão de voz: segurar para falar, soltar para enviar. Toque curto também abre a gravação.
/// Arrastar para a esquerda enquanto segura cancela ([onHoldMove] recebe o deslocamento).
class MicButton extends StatelessWidget {
  const MicButton({
    super.key,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onTap,
    this.onHoldMove,
    this.state = MicState.idle,
    this.size = 68,
    this.ringColor,
  });

  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final VoidCallback onTap;
  final ValueChanged<double>? onHoldMove;
  final MicState state;
  final double size;

  /// Anel em volta (a cor da barra inferior), para o botão "sair" da barra.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Segure para falar um gasto',
    child: GestureDetector(
      onTap: onTap,
      onLongPressStart: (_) => onHoldStart(),
      onLongPressMoveUpdate: (d) => onHoldMove?.call(d.offsetFromOrigin.dx),
      onLongPressEnd: (_) => onHoldEnd(),
      child: MicFace(state: state, size: size, ringColor: ringColor),
    ),
  );
}

/// O desenho do botão de voz, sem gestos (também usado na tela de gravação).
class MicFace extends StatelessWidget {
  const MicFace({super.key, required this.state, this.size = 64, this.ringColor});

  final MicState state;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (fill, glow) = switch (state) {
      MicState.idle => (p.accent, p.accent),
      MicState.recording => (p.record, p.record),
      MicState.understanding => (AppColors.ink, Colors.transparent),
    };
    final ring = ringColor;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size + (ring == null ? 0 : 10),
      height: size + (ring == null ? 0 : 10),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ring ?? Colors.transparent,
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: state == MicState.recording ? 0.22 : 0.4),
            blurRadius: state == MicState.recording ? 0 : 26,
            spreadRadius: state == MicState.recording ? 12 : -2,
            offset: state == MicState.recording ? Offset.zero : const Offset(0, 10),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
        alignment: Alignment.center,
        child: state == MicState.understanding
            ? _Dots(size: size * 0.11)
            : Icon(
                Icons.mic_none_rounded,
                size: size * 0.42,
                color: state == MicState.recording ? p.onRecord : AppColors.ink,
              ),
      ),
    );
  }
}

/// Três pontos dourados pulsando ("Entendendo").
class _Dots extends StatefulWidget {
  const _Dots({required this.size});
  final double size;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.size * 0.35),
            child: Opacity(
              opacity: _opacity(i),
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
              ),
            ),
          ),
      ],
    ),
  );

  double _opacity(int i) {
    final t = (_c.value * 3 - i) % 3;
    return t < 1 ? 1 : 0.35;
  }
}
