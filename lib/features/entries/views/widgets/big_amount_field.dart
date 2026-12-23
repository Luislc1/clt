import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';

class BigAmountField extends StatefulWidget {
  const BigAmountField({super.key, required this.controller});
  final EntryFormController controller;

  @override
  State<BigAmountField> createState() => _BigAmountFieldState();
}

class _BigAmountFieldState extends State<BigAmountField> {
  late final _text = TextEditingController(
    text: widget.controller.draft.amountCents == null
        ? ''
        : Money.formatPlain(widget.controller.draft.amountCents!),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppText.moneyHero.copyWith(
      fontSize: 44,
      color: p.textPrimary,
      letterSpacing: -1.2,
    );
    return Semantics(
      label: 'Valor em reais',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(r'R$ ', style: style.copyWith(fontSize: 24, color: p.textMuted)),
          Flexible(
            child: IntrinsicWidth(
              child: TextField(
                controller: _text,
                autofocus: widget.controller.draft.amountCents == null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                style: style,
                cursorColor: AppColors.goldDeep,
                cursorWidth: 3,
                cursorHeight: 42,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: '0,00',
                  hintStyle: style.copyWith(color: p.border),
                ),
                onChanged: widget.controller.setAmountText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
