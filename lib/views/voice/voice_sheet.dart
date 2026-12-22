import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/voice_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../entry/confirm_entry_sheet.dart';

enum VoiceSheetAction { saved, manual, apiKey }

/// Folha de gravação. Quando a IA responde, ela mesma vira o card de confirmação
/// (valor, categoria e data). Fecha devolvendo uma `VoiceSheetAction` ou nada (cancelou).
class VoiceSheet extends StatefulWidget {
  const VoiceSheet({super.key});

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> {
  @override
  Widget build(BuildContext context) {
    final v = context.watch<VoiceController>();
    final nav = Navigator.of(context);
    final draft = v.state == VoiceState.ready ? v.draft : null;

    return PopScope(
      // Voltar do sistema = cancelar a gravação.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && v.state == VoiceState.listening) v.cancel();
      },
      child: SafeArea(
        child: AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: draft != null
                ? ConfirmEntrySheet(
                    key: ObjectKey(draft),
                    draft: draft,
                    onSaved: () => nav.pop(VoiceSheetAction.saved),
                    onClose: () => nav.pop(),
                    onRecordAgain: () => v.start(),
                  )
                : KeyedSubtree(key: const ValueKey('recording'), child: _recording(context, v)),
          ),
        ),
      ),
    );
  }

  Widget _recording(BuildContext context, VoiceController v) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StatusIcon(state: v.state),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(_title(v), style: context.text.h3, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Text(
            v.transcript.isEmpty ? 'Ex.: “Gastei 45 reais no posto ontem”' : '“${v.transcript}”',
            style: context.text.bodyL.copyWith(
              fontSize: 20,
              color: v.transcript.isEmpty ? context.palette.textMuted : context.palette.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (v.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            v.errorMessage!,
            style: context.text.bodyM.copyWith(color: context.palette.expense),
            textAlign: TextAlign.center,
          ),
          if (v.errorDetail != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              'Detalhe técnico: ${v.errorDetail}',
              style: context.text.bodyS.copyWith(fontSize: 12, color: context.palette.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ],
        const SizedBox(height: 24),
        ..._actions(context, v),
      ],
    ),
  );

  String _title(VoiceController v) => switch (v.state) {
    VoiceState.listening =>
      v.holding ? 'Ouvindo… solte para enviar' : 'Ouvindo… toque em Parar quando terminar',
    VoiceState.processing => 'Entendendo…',
    VoiceState.error => 'Não deu certo',
    VoiceState.ready => 'Pronto',
    VoiceState.idle => 'Preparando o microfone…',
  };

  List<Widget> _actions(BuildContext context, VoiceController v) {
    final nav = Navigator.of(context);
    switch (v.state) {
      case VoiceState.listening:
        return [
          // Também aparece no modo segurar: cobre o caso de soltar antes do microfone abrir.
          FilledButton.icon(
            onPressed: v.stopAndParse,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Parar e enviar'),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () async {
              await v.cancel();
              nav.pop();
            },
            child: const Text('Cancelar'),
          ),
        ];
      case VoiceState.error:
        return [
          if (v.needsApiKey)
            FilledButton(
              onPressed: () => nav.pop(VoiceSheetAction.apiKey),
              child: const Text('Trocar chave da API'),
            )
          else if (v.needsPermission)
            FilledButton(
              onPressed: v.openSystemSettings,
              child: const Text('Abrir ajustes do aparelho'),
            )
          else if (v.transcript.trim().isNotEmpty)
            FilledButton(onPressed: v.parse, child: const Text('Tentar de novo')),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => nav.pop(VoiceSheetAction.manual),
            child: const Text('Lançar manualmente'),
          ),
          TextButton(onPressed: () => nav.pop(), child: const Text('Fechar')),
        ];
      case VoiceState.processing:
        return const [LinearProgressIndicator()];
      case VoiceState.idle:
      case VoiceState.ready:
        return [
          TextButton(
            onPressed: () async {
              await v.cancel();
              nav.pop();
            },
            child: const Text('Cancelar'),
          ),
        ];
    }
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.state});
  final VoiceState state;

  @override
  Widget build(BuildContext context) {
    final isError = state == VoiceState.error;
    final listening = state == VoiceState.listening;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isError ? context.palette.surfaceRaised : context.palette.record,
        boxShadow: [
          if (listening)
            BoxShadow(color: context.palette.record.withValues(alpha: 0.18), spreadRadius: 12),
        ],
      ),
      child: Icon(
        isError ? Icons.error_outline_rounded : Icons.mic_rounded,
        color: isError ? context.palette.expense : context.palette.onRecord,
        size: 30,
      ),
    );
  }
}
