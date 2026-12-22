import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Cartão de vidro do mídia kit: só para elementos que "flutuam" (saldo, gravação, confirmação).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.radius = 26,
    this.blur = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [context.palette.glassFillStrong, context.palette.glassFillFaint],
            ),
            border: Border.all(color: context.palette.glassBorder),
          ),
          child: Stack(
            children: [
              // brilho fino na borda de cima (efeito laca)
              Positioned(
                left: radius / 2,
                right: radius / 2,
                top: 0,
                child: Container(height: 1, color: context.palette.glassHighlight),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}
