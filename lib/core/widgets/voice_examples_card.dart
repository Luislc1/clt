import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';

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
