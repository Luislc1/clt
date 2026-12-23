import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/features/entries/views/confirm_entry_sheet.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';
import 'package:clt/features/voice/views/widgets/listening_panel.dart';
import 'package:clt/features/voice/views/widgets/understood_panel.dart';

enum VoiceResult { saved, manual, apiKey }

class VoiceView extends StatefulWidget {
  const VoiceView({super.key});

  static Future<VoiceResult?> open(BuildContext context) => Navigator.of(context).push<VoiceResult>(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => const VoiceView(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ),
  );

  @override
  State<VoiceView> createState() => _VoiceViewState();
}

class _VoiceViewState extends State<VoiceView> {
  bool _closing = false;

  void _close([VoiceResult? result]) {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop(result);
  }

  Future<void> _cancelAndClose(VoiceController v, [VoiceResult? result]) async {
    if (_closing) return;
    _closing = true;
    await v.cancel();
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final v = context.watch<VoiceController>();
    if (v.cancelled && !_closing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _close() : null);
    }
    final draft = v.state == VoiceState.ready ? v.draft : null;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop &&
            (v.state == VoiceState.listening ||
                v.state == VoiceState.processing ||
                v.state == VoiceState.idle)) {
          v.cancel();
        }
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        child: draft != null
            ? UnderstoodPanel(
                key: ObjectKey(draft),
                transcript: v.transcript,
                onClose: () => _close(),
                sheet: (onDragUpdate, onDragEnd) => ConfirmEntrySheet(
                  draft: draft,
                  onSaved: () => _close(VoiceResult.saved),
                  onClose: () => _close(),
                  onRecordAgain: () => v.start(),
                  fill: true,
                  onHandleDragUpdate: onDragUpdate,
                  onHandleDragEnd: onDragEnd,
                ),
              )
            : ListeningPanel(
                controller: v,
                onClose: () => _cancelAndClose(v),
                onType: () => _cancelAndClose(v, VoiceResult.manual),
                onApiKey: () => _close(VoiceResult.apiKey),
              ),
      ),
    );
  }
}
