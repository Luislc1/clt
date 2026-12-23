import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/investments/controllers/investments_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/views/confirm_entry_sheet.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/investments/views/widgets/reserve_hero.dart';
import 'package:clt/features/investments/views/widgets/next_goal_card.dart';
import 'package:clt/features/investments/views/widgets/movement_tile.dart';

class InvestmentsView extends StatefulWidget {
  const InvestmentsView({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InvestmentsView()));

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
                              ReserveHero(controller: c),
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
                              if (NextGoal.of(c) case final goal?) ...[
                                const SizedBox(height: 18),
                                NextGoalCard(goal: goal),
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
                                for (final m in c.history) MovementTile(movement: m),
                            ],
                          ),
                        ),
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
