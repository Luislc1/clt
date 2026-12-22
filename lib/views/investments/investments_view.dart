import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/investments_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../../models/reserve_movement.dart';
import '../entry/confirm_entry_sheet.dart';
import '../widgets/glass_card.dart';

/// Investimentos: quanto há na reserva de emergência, guardar, retirar e o histórico.
/// Por voz: "coloquei 500 na reserva" abre o mesmo card de confirmação.
class InvestmentsView extends StatefulWidget {
  const InvestmentsView({super.key});

  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InvestmentsView()));
    if (context.mounted) await context.read<HomeController>().load();
  }

  @override
  State<InvestmentsView> createState() => _InvestmentsViewState();
}

class _InvestmentsViewState extends State<InvestmentsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<InvestmentsController>().load(),
    );
  }

  Future<void> _move(ReserveMove move) async {
    final c = context.read<InvestmentsController>();
    if (await ConfirmEntrySheet.show(context, EntryDraft.reserve(move, Dates.today()))) {
      await c.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<InvestmentsController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Investimentos')),
      body: c.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _ReserveCard(controller: c),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _move(ReserveMove.deposit),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Guardar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: c.totalCents > 0 ? () => _move(ReserveMove.withdraw) : null,
                        icon: const Icon(Icons.remove_rounded),
                        label: const Text('Retirar'),
                      ),
                    ),
                  ],
                ),
                Center(
                  child: TextButton(
                    onPressed: () => _move(ReserveMove.adjust),
                    child: const Text('Corrigir o total'),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Histórico', style: context.text.h3),
                const SizedBox(height: 4),
                if (c.history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Nada guardado ainda.',
                      style: context.text.bodyM.copyWith(color: context.palette.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final m in c.history) _MovementTile(movement: m),
                const SizedBox(height: 24),
                const _VoiceHint(),
              ],
            ),
    );
  }
}

class _ReserveCard extends StatelessWidget {
  const _ReserveCard({required this.controller});
  final InvestmentsController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final p = context.palette;
    final covered = c.monthsCovered;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.savings_rounded, size: 18, color: p.accentText),
              const SizedBox(width: 8),
              Text('Reserva de emergência', style: context.text.bodyS),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(Money.format(c.totalCents), style: context.text.moneyXL),
          ),
          const SizedBox(height: 14),
          if (covered == null)
            Text(
              'Com seus custos fixos cadastrados, o app mostra quantos meses a reserva cobre.',
              style: context.text.bodyS,
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: c.goalProgress,
                minHeight: 8,
                backgroundColor: p.shade,
                semanticsLabel: 'Meta da reserva',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Cobre ${_months(covered)} dos seus custos fixos',
              style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              'Meta: ${InvestmentsController.goalMonths} meses '
              '(${Money.format(c.goalCents!)})',
              style: context.text.bodyS,
            ),
          ],
        ],
      ),
    );
  }

  /// 0 → "0 mês", 1 → "1 mês", 2,4 → "2,4 meses".
  static String _months(double m) {
    final rounded = (m * 10).floor() / 10;
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1).replaceAll('.', ',');
    return '$text ${rounded >= 2 || rounded == 0 ? 'meses' : 'mês'}';
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement});
  final ReserveMovement movement;

  Future<void> _delete(BuildContext context) async {
    final c = context.read<InvestmentsController>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Excluir movimento?'),
        content: const Text('O total da reserva volta a ser o de antes dele.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Voltar')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok == true) {
      await c.delete(movement.id!);
      if (context.mounted) await context.read<HomeController>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = movement;
    final positive = m.amountCents > 0;
    final (icon, color) = switch (m.kind) {
      ReserveMove.deposit => (Icons.south_rounded, p.income),
      ReserveMove.withdraw => (Icons.north_rounded, p.expense),
      ReserveMove.adjust => (Icons.tune_rounded, p.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.divider)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: p.surfaceRaised,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.kind.label, style: context.text.bodyM.copyWith(fontWeight: FontWeight.w500)),
                Text(Dates.shortDay(m.date), style: context.text.bodyS.copyWith(fontSize: 12)),
              ],
            ),
          ),
          Text(
            '${positive ? '+' : '−'} ${Money.formatPlain(m.amountCents.abs())}',
            style: AppText.moneyS.copyWith(color: color),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opções',
            icon: Icon(Icons.more_vert_rounded, color: p.textMuted),
            onSelected: (_) => _delete(context),
            itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Excluir'))],
          ),
        ],
      ),
    );
  }
}

class _VoiceHint extends StatelessWidget {
  const _VoiceHint();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.surfaceRaised, borderRadius: BorderRadius.circular(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.mic_rounded, color: p.record, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Também dá para falar',
                  style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
                ),
                for (final t in [
                  'Coloquei 500 na reserva',
                  'Tirei 200 da reserva',
                  'Minha reserva tem 10 mil',
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('“$t”', style: context.text.bodyS.copyWith(color: p.textPrimary)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
