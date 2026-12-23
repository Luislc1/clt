import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';

class AmountHeader extends StatefulWidget {
  const AmountHeader({super.key, required this.controller});
  final EntryFormController controller;

  @override
  State<AmountHeader> createState() => _AmountHeaderState();
}

class _AmountHeaderState extends State<AmountHeader> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late bool _editing;

  @override
  void initState() {
    super.initState();
    _editing = widget.controller.draft.amountCents == null;
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing && widget.controller.draft.amountCents != null) {
        setState(() => _editing = false);
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEditing() {
    final cents = widget.controller.draft.amountCents;
    _text.text = cents == null ? '' : Money.formatPlain(cents);
    _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final p = context.palette;
    final isExpense = d.type == EntryType.expense;
    final color = c.isReserve ? p.textPrimary : (isExpense ? p.expense : p.income);
    final style = AppText.moneyHero.copyWith(fontSize: 38, color: color, letterSpacing: 0);
    final caption = c.isReserve
        ? (c.reserveMove == ReserveMove.adjust ? 'total da reserva' : 'valor')
        : (d.recurrence == RecurrenceKind.installment
              ? 'total'
              : (isExpense ? 'despesa' : 'receita'));

    final Widget amount;
    if (_editing) {
      amount = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(r'R$ ', style: style),
          Flexible(
            child: IntrinsicWidth(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                style: style,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: '0,00',
                  hintStyle: style.copyWith(color: p.textMuted),
                ),
                onChanged: c.setAmountText,
                onSubmitted: (_) => _focus.unfocus(),
              ),
            ),
          ),
        ],
      );
    } else {
      amount = Semantics(
        button: true,
        hint: 'Toque para corrigir o valor',
        child: GestureDetector(
          onTap: _startEditing,
          child: Text(Money.format(d.amountCents ?? 0), style: style),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: amount),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(caption, style: AppText.bodyM.copyWith(color: p.textSecondary)),
        ),
      ],
    );
  }
}
