import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/features/voice/views/transcript_marks.dart';

class VoiceHintChips extends StatelessWidget {
  const VoiceHintChips({super.key, required this.hints});
  final TranscriptHints hints;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 10,
    children: [
      _hint('Quanto', hints.amount),
      _hint('Onde', hints.place),
      _hint('Quando', hints.when),
      _hint('Parcelas ou mensal', hints.recurring),
    ],
  );

  Widget _hint(String text, bool done) => Semantics(
    label: done ? '$text: já falou' : '$text: falta falar',
    excludeSemantics: true,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: done ? const Color(0xFF2A2614) : AppColors.voiceRaised,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done) ...[
            const Icon(Icons.check_rounded, size: 14, color: AppColors.gold),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppText.bodyM.copyWith(
              fontSize: 12,
              color: done ? AppColors.gold : AppColors.voiceText.withValues(alpha: 0.85),
              fontWeight: done ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}
