import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/core/widgets/ui.dart';

class UnderstoodPanel extends StatefulWidget {
  const UnderstoodPanel({
    super.key,
    required this.transcript,
    required this.onClose,
    required this.sheet,
  });

  final String transcript;
  final VoidCallback onClose;

  final Widget Function(GestureDragUpdateCallback, GestureDragEndCallback) sheet;

  static const closeFraction = 0.25;
  static const closeVelocity = 700.0;

  @override
  State<UnderstoodPanel> createState() => _UnderstoodState();
}

class _UnderstoodState extends State<UnderstoodPanel> with SingleTickerProviderStateMixin {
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
    final fast = (d.primaryVelocity ?? 0) > UnderstoodPanel.closeVelocity;
    if (fast || _offset.value > _cardHeight * UnderstoodPanel.closeFraction) {
      _closing = true;
      _offset
          .animateTo(_cardHeight, duration: const Duration(milliseconds: 180), curve: Curves.easeIn)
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
