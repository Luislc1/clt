import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Botão de voz: segurar para falar, soltar para enviar. Toque curto também abre a gravação.
class MicButton extends StatelessWidget {
  const MicButton({
    super.key,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onTap,
    this.listening = false,
  });

  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final VoidCallback onTap;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Segure para falar um gasto',
      child: GestureDetector(
        onTap: onTap,
        onLongPressStart: (_) => onHoldStart(),
        onLongPressEnd: (_) => onHoldEnd(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.palette.record,
            boxShadow: [
              BoxShadow(
                color: context.palette.record.withValues(alpha: listening ? 0.22 : 0.10),
                spreadRadius: listening ? 16 : 10,
              ),
              BoxShadow(
                color: context.palette.record.withValues(alpha: 0.05),
                spreadRadius: listening ? 30 : 22,
              ),
            ],
          ),
          child: Icon(Icons.mic_rounded, size: 32, color: context.palette.onRecord),
        ),
      ),
    );
  }
}
