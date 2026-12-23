import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/investments/controllers/investments_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/investments/models/reserve_movement.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/investments/models/reserve_move.dart';

class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.movement});
  final ReserveMovement movement;

  Future<void> _delete(BuildContext context) async {
    final c = context.read<InvestmentsController>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Excluir “${movement.kind.label}”?'),
        content: const Text('O total da reserva volta a ser o de antes dele.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Voltar')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok == true) {
      await c.delete(movement.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = movement;
    final positive = m.amountCents > 0;
    final (icon, tone) = switch (m.kind) {
      ReserveMove.deposit => (Icons.south_rounded, p.tone('mercado')),
      ReserveMove.withdraw => (Icons.north_rounded, p.tone('alimentacao')),
      ReserveMove.adjust => (Icons.tune_rounded, p.tone('moradia')),
    };
    final amountColor = switch (m.kind) {
      ReserveMove.deposit => p.income,
      ReserveMove.withdraw => p.expense,
      ReserveMove.adjust => p.textPrimary,
    };
    final when = [Dates.compactDay(m.date), if (m.byVoice) 'por voz'].join(' · ');
    return Semantics(
      button: true,
      hint: 'Excluir',
      child: InkWell(
        onTap: () => _delete(context),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.divider)),
          ),
          child: Row(
            children: [
              IconTile(icon: icon, background: tone.tint, foreground: tone.icon, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.kind.label, style: context.text.h3),
                    const SizedBox(height: 2),
                    Text(when, style: context.text.bodyS),
                  ],
                ),
              ),
              Text(
                '${positive ? '+' : '−'}${Money.formatPlain(m.amountCents.abs())}',
                style: AppText.moneyM.copyWith(color: amountColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
