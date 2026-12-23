import 'package:material_ui/material_ui.dart';

import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/features/voice/views/widgets/mic_button.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';

class BigMic extends StatelessWidget {
  const BigMic({super.key, required this.controller});
  final VoiceController controller;

  @override
  Widget build(BuildContext context) {
    final v = controller;
    final state = switch (v.state) {
      VoiceState.listening || VoiceState.idle => MicState.recording,
      _ => MicState.understanding,
    };
    final mic = Container(
      width: 132,
      height: 132,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: state == MicState.recording
              ? AppColors.voiceRecord.withValues(alpha: 0.5)
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: MicFace(state: state, size: 92),
    );
    if (v.state != VoiceState.listening || v.holding) return ExcludeSemantics(child: mic);
    return Semantics(
      button: true,
      label: 'Enviar o que falei',
      child: GestureDetector(onTap: v.stopAndParse, child: mic),
    );
  }
}
