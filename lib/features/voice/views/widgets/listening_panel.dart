import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/features/voice/views/transcript_marks.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';
import 'package:clt/features/voice/views/widgets/transcript_text.dart';
import 'package:clt/features/voice/views/widgets/voice_state_pill.dart';
import 'package:clt/features/voice/views/widgets/waveform.dart';
import 'package:clt/features/voice/views/widgets/voice_hint_chips.dart';
import 'package:clt/features/voice/views/widgets/big_mic.dart';
import 'package:clt/features/voice/views/widgets/voice_error_block.dart';

class ListeningPanel extends StatelessWidget {
  const ListeningPanel({
    super.key,
    required this.controller,
    required this.onClose,
    required this.onType,
    required this.onApiKey,
  });

  final VoiceController controller;
  final VoidCallback onClose;
  final VoidCallback onType;
  final VoidCallback onApiKey;

  @override
  Widget build(BuildContext context) {
    final v = controller;
    final listening = v.state == VoiceState.listening;
    final marks = markTranscript(v.transcript);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.voiceOverlay,
      child: Material(
        color: AppColors.voiceBackground,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: listening ? 1 : 0,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, 1.35),
                      radius: 1.05,
                      colors: [AppColors.voiceGlow, AppColors.voiceBackground],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        DarkCircleButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Cancelar',
                          onTap: onClose,
                        ),
                        Expanded(
                          child: Center(child: VoiceStatePill(controller: v)),
                        ),
                        const SizedBox(width: 44),
                      ],
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 64),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v.transcript.isEmpty ? 'FALE O GASTO' : 'VOCÊ DISSE',
                              style: AppText.label.copyWith(
                                color: AppColors.voiceMuted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Semantics(
                              liveRegion: true,
                              child: TranscriptText(
                                marks: marks,
                                placeholder: v.transcript.isEmpty,
                                cursor: listening,
                              ),
                            ),
                            if (v.state == VoiceState.error) VoiceErrorBlock(controller: v),
                          ],
                        ),
                      ),
                    ),
                    if (listening) ...[
                      Waveform(levels: v.levels),
                      const SizedBox(height: 28),
                      VoiceHintChips(hints: hintsFor(v.transcript, marks)),
                      const SizedBox(height: 56),
                    ],
                    if (v.state == VoiceState.error)
                      ..._errorActions(v)
                    else ...[
                      Center(child: BigMic(controller: v)),
                      const SizedBox(height: 16),
                      Text(
                        _instruction(v),
                        style: AppText.h3.copyWith(
                          color: v.cancelArmed ? AppColors.voiceRecordText : AppColors.voiceText,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      if (listening && v.holding)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.arrow_back_rounded,
                              size: 16,
                              color: AppColors.voiceMuted,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Arraste para cancelar',
                              style: AppText.bodyM.copyWith(color: AppColors.voiceMuted),
                            ),
                          ],
                        )
                      else
                        const SizedBox(height: 18),
                    ],
                    const SizedBox(height: 14),
                    Center(
                      child: TextButton(
                        onPressed: onType,
                        style: TextButton.styleFrom(foregroundColor: AppColors.gold),
                        child: Text(
                          'Digitar em vez de falar',
                          style: AppText.bodyM.copyWith(
                            color: AppColors.gold,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _instruction(VoiceController v) => switch (v.state) {
    VoiceState.listening =>
      v.holding
          ? (v.cancelArmed ? 'Solte para cancelar' : 'Solte para enviar')
          : 'Toque para enviar',
    VoiceState.processing => 'Entendendo…',
    VoiceState.idle => 'Preparando o microfone…',
    VoiceState.ready || VoiceState.error => '',
  };

  List<Widget> _errorActions(VoiceController v) => [
    if (v.needsApiKey)
      FilledButton(onPressed: onApiKey, child: const Text('Trocar chave da API'))
    else if (v.needsPermission)
      FilledButton(onPressed: v.openSystemSettings, child: const Text('Abrir ajustes do aparelho'))
    else if (v.transcript.trim().isNotEmpty)
      FilledButton(onPressed: v.parse, child: const Text('Tentar de novo'))
    else
      FilledButton(onPressed: () => v.start(), child: const Text('Falar de novo')),
    const SizedBox(height: 10),
    OutlinedButton(
      onPressed: onClose,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.voiceText,
        backgroundColor: AppColors.voiceRaised,
        side: const BorderSide(color: AppColors.voiceBorder),
      ),
      child: const Text('Fechar'),
    ),
  ];
}
