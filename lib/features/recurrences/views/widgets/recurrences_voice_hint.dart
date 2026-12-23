import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/ui.dart';

class RecurrencesVoiceHint extends StatelessWidget {
  const RecurrencesVoiceHint({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final strong = context.text.bodyM.copyWith(fontWeight: FontWeight.w700);
    return DashedBox(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.mic_none_rounded, color: p.alertText, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: context.text.bodyM.copyWith(color: p.textSecondary, height: 1.4),
                children: [
                  const TextSpan(text: 'Para adicionar, fale: '),
                  TextSpan(text: '“Assinei a Netflix, 55,90 por mês”', style: strong),
                  const TextSpan(text: ' ou '),
                  TextSpan(text: '“Comprei um fone em 5 vezes”', style: strong),
                  const TextSpan(text: '. Para tirar: '),
                  TextSpan(text: '“Cancelei a Netflix”', style: strong),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
