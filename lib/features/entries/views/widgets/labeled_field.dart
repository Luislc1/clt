import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';

class LabeledField extends StatefulWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.hint,
    required this.initial,
    required this.onChanged,
    this.optional = false,
  });

  final String label;
  final String hint;
  final String? initial;
  final ValueChanged<String> onChanged;
  final bool optional;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  late final _text = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: p.surfaceRaised, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(widget.label, style: AppText.bodyM.copyWith(color: p.textSecondary)),
          ),
          Expanded(
            child: TextField(
              controller: _text,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              style: AppText.bodyL.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                hintText: widget.hint,
                hintStyle: AppText.bodyL.copyWith(color: p.textMuted),
              ),
              onChanged: (v) {
                if (widget.optional) setState(() {});
                widget.onChanged(v);
              },
            ),
          ),
          if (widget.optional && _text.text.isEmpty)
            Text('opcional', style: AppText.caption.copyWith(color: p.textMuted)),
        ],
      ),
    );
  }
}
