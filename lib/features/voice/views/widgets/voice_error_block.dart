import 'package:material_ui/material_ui.dart';

import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';

class VoiceErrorBlock extends StatelessWidget {
  const VoiceErrorBlock({super.key, required this.controller});
  final VoiceController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.voicePill,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            controller.errorMessage ?? '',
            style: AppText.bodyL.copyWith(color: AppColors.voiceText, fontWeight: FontWeight.w600),
          ),
          if (controller.errorDetail != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              'Detalhe técnico: ${controller.errorDetail}',
              style: AppText.caption.copyWith(color: AppColors.voiceMuted),
            ),
          ],
        ],
      ),
    ),
  );
}

class DarkCircleButton extends StatelessWidget {
  const DarkCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: AppColors.voiceRaised,
      shape: const CircleBorder(side: BorderSide(color: AppColors.voiceBorder)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(icon, color: AppColors.voiceText, size: 22, semanticLabel: tooltip),
        ),
      ),
    ),
  );
}
