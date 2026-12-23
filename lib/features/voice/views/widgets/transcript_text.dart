import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/features/voice/views/transcript_marks.dart';

class TranscriptText extends StatelessWidget {
  const TranscriptText({
    super.key,
    required this.marks,
    required this.placeholder,
    required this.cursor,
  });

  final List<TranscriptMark> marks;
  final bool placeholder;
  final bool cursor;

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      fontFamily: AppText.display,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.6,
      color: AppColors.voiceText,
    );
    if (placeholder) {
      return Text(
        'Quanto, onde e quando. Ex.: “Gastei 45 no posto ontem”',
        style: base.copyWith(color: AppColors.voiceMuted.withValues(alpha: 0.7), fontSize: 22),
      );
    }
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final m in marks)
            TextSpan(
              text: m.text,
              style: switch (m.kind) {
                MarkKind.amount => const TextStyle(color: AppColors.gold),
                MarkKind.place => const TextStyle(color: AppColors.voicePlace),
                MarkKind.plain => null,
              },
            ),
          if (cursor) const WidgetSpan(child: _BlinkingCursor()),
        ],
      ),
    );
  }
}

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor();

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _c.drive(CurveTween(curve: const Interval(0, 0.5, curve: Curves.easeInOut))),
    child: Container(
      width: 3,
      height: 32,
      margin: const EdgeInsets.only(left: 2),
      color: AppColors.voiceText,
    ),
  );
}
