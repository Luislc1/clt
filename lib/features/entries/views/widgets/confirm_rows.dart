import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';

TextStyle confirmValueStyle(BuildContext context) =>
    AppText.bodyL.copyWith(color: context.palette.textPrimary, fontWeight: FontWeight.w600);

class ConfirmRow extends StatelessWidget {
  const ConfirmRow({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.trailing = Icons.chevron_right_rounded,
    this.error,
    this.note,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final IconData trailing;
  final String? error;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 43),
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.divider)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 104,
                  child: Text(label, style: AppText.bodyM.copyWith(color: p.textSecondary)),
                ),
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: child),
                ),
                const SizedBox(width: 8),
                Icon(trailing, size: 18, color: p.textMuted),
              ],
            ),
            if (error != null || note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 104),
                child: Text(
                  error ?? note!,
                  style: AppText.bodyS.copyWith(color: error != null ? p.alertText : p.accentText),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ConfirmTextRow extends StatefulWidget {
  const ConfirmTextRow({
    super.key,
    required this.label,
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<ConfirmTextRow> createState() => _TextRowState();
}

class _TextRowState extends State<ConfirmTextRow> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) setState(() => _editing = false);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _edit() {
    _text.text = widget.value ?? '';
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = widget.value;
    return ConfirmRow(
      label: widget.label,
      onTap: _editing ? null : _edit,
      trailing: Icons.edit_outlined,
      child: _editing
          ? TextField(
              controller: _text,
              focusNode: _focus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              style: confirmValueStyle(context),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: widget.hint,
              ),
              onChanged: widget.onChanged,
              onSubmitted: (_) => _focus.unfocus(),
            )
          : Text(
              value ?? 'Opcional',
              style: value == null
                  ? AppText.bodyL.copyWith(color: p.textMuted)
                  : confirmValueStyle(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
    );
  }
}

class MissingHint extends StatelessWidget {
  const MissingHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppText.bodyL.copyWith(color: context.palette.alertText, fontWeight: FontWeight.w600),
  );
}
