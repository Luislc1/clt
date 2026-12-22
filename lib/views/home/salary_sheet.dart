import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';

/// Folha para informar o salário do mês exibido. Vale só para aquele mês.
class SalarySheet extends StatefulWidget {
  const SalarySheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const SalarySheet(),
  );

  @override
  State<SalarySheet> createState() => _SalarySheetState();
}

class _SalarySheetState extends State<SalarySheet> {
  late final TextEditingController _text;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final cents = context.read<HomeController>().summary.salaryCents;
    _text = TextEditingController(text: cents == null ? '' : Money.formatPlain(cents));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save(int? cents) async {
    setState(() => _saving = true);
    await context.read<HomeController>().setSalary(cents);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeController>();
    final month = Dates.monthLabel(home.month).toLowerCase();
    final cents = Money.parse(_text.text);
    final hasSalary = home.summary.salaryCents != null;
    final style = AppText.moneyM.copyWith(fontSize: 30, color: context.palette.income);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Salário de $month', style: context.text.h3),
              const SizedBox(height: 6),
              Text(
                'Vale só para este mês. Quando o mês virar, o app pede o valor de novo.',
                style: context.text.bodyS,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(r'R$ ', style: style),
                  Flexible(
                    child: IntrinsicWidth(
                      child: TextField(
                        controller: _text,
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
                          hintStyle: style.copyWith(color: context.palette.textMuted),
                        ),
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => cents == null ? null : _save(cents),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving || cents == null ? null : () => _save(cents),
                      child: const Text('Salvar'),
                    ),
                  ),
                ],
              ),
              if (hasSalary)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: TextButton(
                    onPressed: _saving ? null : () => _save(null),
                    child: Text(
                      'Remover salário deste mês',
                      style: TextStyle(color: context.palette.expense),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
