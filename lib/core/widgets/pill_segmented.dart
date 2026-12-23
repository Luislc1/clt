import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';

class PillSegmented<T> extends StatelessWidget {
  const PillSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.track,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  final Color? track;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: track ?? p.surfaceRaised,
        borderRadius: BorderRadius.circular(99),
        border: track == null ? null : Border.all(color: p.border),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: value == selected ? p.ink : Colors.transparent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: AppText.bodyM.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: value == selected ? p.onInk : p.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
