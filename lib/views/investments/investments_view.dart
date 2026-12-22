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
import '../widgets/ui.dart';

/// Reserva de emergência (mídia kit v2, "06 Reserva"): o total, quantos meses dos custos
/// fixos ele cobre, a próxima meta, guardar, retirar e o histórico (RF-13).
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
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: 'Reserva'),
            Expanded(
              child: c.loading
                  ? const Center(child: CircularProgressIndicator())
                  : CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          sliver: SliverList.list(
                            children: [
                              _ReserveHero(controller: c),
                              const SizedBox(height: 18),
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
                                      onPressed: c.totalCents > 0
                                          ? () => _move(ReserveMove.withdraw)
                                          : null,
                                      icon: const Icon(Icons.remove_rounded),
                                      label: const Text('Retirar'),
                                    ),
                                  ),
                                ],
                              ),
                              if (_NextGoal.of(c) case final goal?) ...[
                                const SizedBox(height: 18),
                                _NextGoalCard(goal: goal),
                              ],
                              const SizedBox(height: 26),
                              SectionLabel(
                                'Histórico',
                                trailing: LinkText(
                                  'Corrigir o total',
                                  onTap: () => _move(ReserveMove.adjust),
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (c.history.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 24),
                                  child: Text(
                                    'Nada guardado ainda.',
                                    style: context.text.bodyM.copyWith(
                                      color: context.palette.textSecondary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              else
                                for (final m in c.history) _MovementTile(movement: m),
                            ],
                          ),
                        ),
                        // Os exemplos de voz ficam no pé da tela quando sobra espaço.
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(20, 28, 20, 24),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: VoiceExamplesCard(
                                title: 'Também dá para falar',
                                examples: [
                                  'Coloquei 500 na reserva',
                                  'Tirei 200 da reserva',
                                  'Minha reserva tem 10 mil',
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartão verde: total, "Cobre 8,4 meses dos seus custos fixos" e a régua até 12 meses,
/// com a marca da meta (6 meses) no meio.
class _ReserveHero extends StatelessWidget {
  const _ReserveHero({required this.controller});
  final InvestmentsController controller;

  static const scaleMonths = InvestmentsController.goalMonths * 2;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = controller;
    final covered = c.monthsCovered;
    final reached = covered != null && covered >= InvestmentsController.goalMonths;
    final soft = p.onHero.withValues(alpha: 0.85);
    return Container(
      decoration: BoxDecoration(color: p.reserveHero, borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: HeroRings(
        color: p.onHero.withValues(alpha: 0.10),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.savings_outlined, color: soft, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Reserva de emergência',
                      style: AppText.bodyL.copyWith(color: soft, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (reached)
                    const StatusPill(
                      text: 'Meta batida',
                      icon: Icons.check_rounded,
                      background: AppColors.gold,
                      foreground: AppColors.ink,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Money.format(c.totalCents),
                  style: AppText.moneyHero.copyWith(
                    color: p.onHero,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                covered == null
                    ? 'Cadastre seus custos fixos para ver quantos meses ela cobre.'
                    : 'Cobre ${monthsLabel(covered)} dos seus custos fixos',
                style: AppText.bodyL.copyWith(
                  color: covered == null ? soft : p.onHero,
                  fontWeight: covered == null ? FontWeight.w400 : FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
              if (covered != null) ...[
                const SizedBox(height: 16),
                _GoalRuler(months: covered, color: p.onHero),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Régua de 0 a 12 meses, preenchida em ouro, com um traço branco na meta (6 meses).
class _GoalRuler extends StatelessWidget {
  const _GoalRuler({required this.months, required this.color});
  final double months;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const scale = _ReserveHero.scaleMonths;
    final value = (months / scale).clamp(0, 1).toDouble();
    final label = AppText.bodyS.copyWith(color: color.withValues(alpha: 0.85));
    return Semantics(
      label: 'Reserva: ${monthsLabel(months)} de ${InvestmentsController.goalMonths} da meta',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: 16,
            child: LayoutBuilder(
              builder: (_, box) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Container(
                    height: 10,
                    width: box.maxWidth * value,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  Positioned(
                    left: box.maxWidth / 2 - 1,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 2,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('0', style: label),
              Expanded(
                child: Text(
                  '${InvestmentsController.goalMonths} meses · meta',
                  style: label,
                  textAlign: TextAlign.center,
                ),
              ),
              Text('$scale meses', style: label),
            ],
          ),
        ],
      ),
    );
  }
}

/// A próxima meta: 6 meses enquanto não bateu, depois 12. Some quando passa de 12.
class _NextGoal {
  const _NextGoal(this.months, this.goalCents, this.missingCents);
  final int months;
  final int goalCents;
  final int missingCents;

  static _NextGoal? of(InvestmentsController c) {
    if (c.fixedCostsCents <= 0) return null;
    for (final months in const [
      InvestmentsController.goalMonths,
      InvestmentsController.goalMonths * 2,
    ]) {
      final goal = c.fixedCostsCents * months;
      if (c.totalCents < goal) return _NextGoal(months, goal, goal - c.totalCents);
    }
    return null;
  }
}

class _NextGoalCard extends StatelessWidget {
  const _NextGoalCard({required this.goal});
  final _NextGoal goal;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconTile(
            icon: Icons.adjust_rounded,
            background: p.heroMini,
            foreground: p.accentText,
            size: 46,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Próxima meta', style: context.text.bodyS),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      style: context.text.bodyL.copyWith(fontWeight: FontWeight.w700),
                      children: [
                        TextSpan(text: '${goal.months} meses · '),
                        TextSpan(
                          text: Money.format(goal.goalCents),
                          style: AppText.moneyM.copyWith(color: p.textPrimary, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Faltam ${Money.format(goal.missingCents)}',
                  style: context.text.bodyS.copyWith(
                    color: p.accentText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement});
  final ReserveMovement movement;

  Future<void> _delete(BuildContext context) async {
    final c = context.read<InvestmentsController>();
    final home = context.read<HomeController>();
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
      await home.load();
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
