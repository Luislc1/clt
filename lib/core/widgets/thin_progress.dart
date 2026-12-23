import 'package:material_ui/material_ui.dart';

class ThinProgress extends StatelessWidget {
  const ThinProgress({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    this.height = 8,
    this.semanticsLabel,
  });

  final double value;
  final Color color;
  final Color track;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    value: '${(value.clamp(0, 1) * 100).round()}%',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1).toDouble(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
