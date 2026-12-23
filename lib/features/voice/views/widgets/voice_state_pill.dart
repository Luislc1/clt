import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';

class VoiceStatePill extends StatefulWidget {
  const VoiceStatePill({super.key, required this.controller});
  final VoiceController controller;

  @override
  State<VoiceStatePill> createState() => _StatePillState();
}

class _StatePillState extends State<VoiceStatePill> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && widget.controller.state == VoiceState.listening) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.controller;
    final (text, color, fill) = switch (v.state) {
      VoiceState.listening => (
        'Ouvindo · ${_elapsed(v.listeningSince)}',
        AppColors.voiceRecordText,
        AppColors.voicePill,
      ),
      VoiceState.processing => ('Entendendo', AppColors.gold, const Color(0xFF2A2614)),
      VoiceState.error => ('Não deu certo', AppColors.voiceRecordText, AppColors.voicePill),
      _ => ('Preparando', AppColors.voiceMuted, AppColors.voiceRaised),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: AppText.bodyM.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  static String _elapsed(DateTime? since) {
    if (since == null) return '0:00';
    final s = DateTime.now().difference(since).inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}
