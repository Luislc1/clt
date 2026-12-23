import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/entries/views/entry_pickers.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/entries/controllers/entry_field.dart';
import 'package:clt/features/entries/views/widgets/confirm_rows.dart';
import 'package:clt/features/entries/views/widgets/amount_header.dart';

class ReserveBody extends StatelessWidget {
  const ReserveBody({super.key, required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final move = c.reserveMove;
    final note = switch (move) {
      ReserveMove.deposit => 'Sai do saldo do mês e entra na reserva.',
      ReserveMove.withdraw => 'Sai da reserva e volta para o saldo do mês.',
      ReserveMove.adjust =>
        'A reserva passa a ter esse total (hoje: ${Money.format(c.reserveTotalCents)}). '
            'O saldo do mês não muda.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillSegmented<ReserveMove>(
          options: const [
            (ReserveMove.deposit, 'Guardar'),
            (ReserveMove.withdraw, 'Retirar'),
            (ReserveMove.adjust, 'Corrigir'),
          ],
          selected: move,
          onChanged: c.setReserveMove,
        ),
        const SizedBox(height: 18),
        AmountHeader(controller: c),
        const SizedBox(height: 6),
        if (move != ReserveMove.adjust)
          ConfirmRow(
            label: 'Data',
            onTap: () => pickEntryDate(context, c),
            error: c.errors[EntryField.date],
            child: Text(
              Dates.friendlyDay(c.draft.date ?? Dates.today()),
              style: confirmValueStyle(context),
            ),
          ),
        const SizedBox(height: 16),
        InfoBox(icon: Icons.savings_outlined, iconColor: context.palette.income, child: Text(note)),
      ],
    );
  }
}
