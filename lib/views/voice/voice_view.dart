import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/voice_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_theme.dart';
import '../entry/confirm_entry_sheet.dart';
import '../widgets/mic_button.dart';
import '../widgets/ui.dart';
import 'transcript_marks.dart';

/// Como a tela de voz fechou.
enum VoiceResult { saved, manual, apiKey }

/// Gravação em tela cheia (mídia kit v2, "02 Gravando"): escura, com o que a pessoa disse
/// em letras grandes, a onda da voz e o microfone vermelho. Quando a IA responde, a tela
/// vira o "Entendi assim" (o card de confirmação sobe de baixo).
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

  /// Fecha já marcando para o "cancelou" do controller não fechar de novo.
  Future<void> _cancelAndClose(VoiceController v, [VoiceResult? result]) async {
    if (_closing) return;
    _closing = true;
    await v.cancel();
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final v = context.watch<VoiceController>();
    // Cancelou (X, voltar ou arrastou para a esquerda): fecha a tela.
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
            ? _Understood(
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
            : _Listening(
                controller: v,
                onClose: () => _cancelAndClose(v),
                onType: () => _cancelAndClose(v, VoiceResult.manual),
                onApiKey: () => _close(VoiceResult.apiKey),
              ),
      ),
    );
  }
}

/// "Gravando": escuro, transcrição grande, onda e microfone vermelho.
class _Listening extends StatelessWidget {
  const _Listening({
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
            // Brilho vermelho embaixo, só enquanto grava.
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
                        _DarkCircle(icon: Icons.close_rounded, tooltip: 'Cancelar', onTap: onClose),
                        Expanded(
                          child: Center(child: _StatePill(controller: v)),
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
                              child: _TranscriptText(
                                marks: marks,
                                placeholder: v.transcript.isEmpty,
                                cursor: listening,
                              ),
                            ),
                            if (v.state == VoiceState.error) _ErrorBlock(controller: v),
                          ],
                        ),
                      ),
                    ),
                    if (listening) ...[
                      _Waveform(levels: v.levels),
                      const SizedBox(height: 28),
                      _HintChips(hints: hintsFor(v.transcript, marks)),
                      const SizedBox(height: 56),
                    ],
                    if (v.state == VoiceState.error)
                      ..._errorActions(v)
                    else ...[
                      Center(child: _BigMic(controller: v)),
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

/// A frase em letras grandes, com valores em ouro e o lugar em azul.
class _TranscriptText extends StatelessWidget {
  const _TranscriptText({required this.marks, required this.placeholder, required this.cursor});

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

/// "● Ouvindo · 0:06", "Entendendo…", "Não deu certo".
class _StatePill extends StatefulWidget {
  const _StatePill({required this.controller});
  final VoiceController controller;

  @override
  State<_StatePill> createState() => _StatePillState();
}

class _StatePillState extends State<_StatePill> {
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

/// A onda da voz em ouro: uma barra por leitura de volume, a mais nova à direita.
/// Sem leitura do aparelho, a onda respira devagar para mostrar que está ouvindo.
class _Waveform extends StatefulWidget {
  const _Waveform({required this.levels});
  final List<double> levels;

  @override
  State<_Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<_Waveform> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 64,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(painter: _WavePainter(widget.levels, _c.value)),
      ),
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.levels, this.t);
  final List<double> levels;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = levels.length;
    const barWidth = 3.5;
    final gap = (size.width * 0.66 - n * barWidth) / (n - 1);
    final left = (size.width - (n * barWidth + (n - 1) * gap)) / 2;
    final mid = size.height / 2;
    for (var i = 0; i < n; i++) {
      // Respiração de fundo + o volume real, mais alto no meio da onda.
      final idle = 0.16 + 0.12 * math.sin(t * 2 * math.pi + i * 0.55);
      final shape = 0.55 + 0.45 * math.sin(math.pi * (i + 0.5) / n);
      final level = math.max(idle, levels[i] * shape);
      final h = math.max(10.0, level * size.height);
      final paint = Paint()
        ..color = AppColors.gold.withValues(alpha: levels[i] > 0.05 ? 1 : 0.45)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = barWidth;
      final x = left + i * (barWidth + gap) + barWidth / 2;
      canvas.drawLine(Offset(x, mid - h / 2 + 3), Offset(x, mid + h / 2 - 3), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.t != t || old.levels != levels;
}

/// Dicas do que falar; acendem em ouro quando a frase já tem aquilo.
class _HintChips extends StatelessWidget {
  const _HintChips({required this.hints});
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

/// O microfone grande: vermelho com anel gravando (toque envia no modo "toque para parar"),
/// tinta com três pontos enquanto a IA entende.
class _BigMic extends StatelessWidget {
  const _BigMic({required this.controller});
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

/// Erro: a mensagem em português e o detalhe técnico pequeno, para diagnóstico.
class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.controller});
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

class _DarkCircle extends StatelessWidget {
  const _DarkCircle({required this.icon, required this.tooltip, required this.onTap});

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

/// "Entendi assim": o X e o balão do que foi dito em cima, e o card branco subindo de baixo.
/// O X fecha sem lançar; arrastar o topo do card para baixo também (RF-03).
class _Understood extends StatefulWidget {
  const _Understood({
    super.key,
    required this.transcript,
    required this.onClose,
    required this.sheet,
  });

  final String transcript;
  final VoidCallback onClose;

  /// O card, que recebe o que fazer quando o topo dele é arrastado.
  final Widget Function(GestureDragUpdateCallback, GestureDragEndCallback) sheet;

  /// Arrastou mais que isso da altura do card, ou soltou rápido para baixo: fecha.
  static const closeFraction = 0.25;
  static const closeVelocity = 700.0;

  @override
  State<_Understood> createState() => _UnderstoodState();
}

class _UnderstoodState extends State<_Understood> with SingleTickerProviderStateMixin {
  // Quanto o card desceu, em pixels.
  late final _offset = AnimationController.unbounded(vsync: this);
  double _cardHeight = 0;
  bool _closing = false;

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (_closing) return;
    _offset.value = math.max(0, _offset.value + d.delta.dy);
  }

  void _onDragEnd(DragEndDetails d) {
    if (_closing) return;
    final fast = (d.primaryVelocity ?? 0) > _Understood.closeVelocity;
    if (fast || _offset.value > _cardHeight * _Understood.closeFraction) {
      _closing = true;
      _offset
          .animateTo(_cardHeight, duration: const Duration(milliseconds: 180), curve: Curves.easeIn)
          // Só fecha se a animação terminar (cancelada, a tela já saiu por outro caminho).
          .then((_) => mounted ? widget.onClose() : null);
    } else {
      _offset.animateTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final said = widget.transcript.trim();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayFor(Theme.of(context).brightness),
      child: Material(
        color: p.backdrop,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        CircleIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Fechar',
                          onPressed: widget.onClose,
                        ),
                        const Spacer(),
                        if (said.isNotEmpty)
                          Text(
                            'Você disse',
                            style: AppText.bodyS.copyWith(
                              color: p.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    if (said.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        margin: const EdgeInsets.only(left: 16),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
                        decoration: BoxDecoration(
                          color: p.night,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '“$said”',
                          style: AppText.bodyL.copyWith(color: p.onNight),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    _cardHeight = box.maxHeight;
                    return AnimatedBuilder(
                      animation: _offset,
                      builder: (context, child) =>
                          Transform.translate(offset: Offset(0, _offset.value), child: child),
                      child: Material(
                        color: p.surface,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: widget.sheet(_onDragUpdate, _onDragEnd),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
