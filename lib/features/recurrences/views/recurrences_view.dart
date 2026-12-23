import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/recurrences/controllers/recurrences_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/views/widgets/committed_hero.dart';
import 'package:clt/features/recurrences/views/widgets/charge_calendar.dart';
import 'package:clt/features/recurrences/views/widgets/recurrence_tile.dart';
import 'package:clt/features/recurrences/views/widgets/recurrences_voice_hint.dart';

class RecurrencesView extends StatefulWidget {
  const RecurrencesView({super.key, this.monthIncomeCents = 0});

  final int monthIncomeCents;

  static Future<void> open(BuildContext context, {int monthIncomeCents = 0}) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => RecurrencesView(monthIncomeCents: monthIncomeCents)));

  @override
  State<RecurrencesView> createState() => _RecurrencesViewState();
}

class _RecurrencesViewState extends State<RecurrencesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<RecurrencesController>().load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<RecurrencesController>();
    final sections = [
      (RecurrenceKind.fixedBill, 'Contas fixas'),
      (RecurrenceKind.subscription, 'Assinaturas'),
      (RecurrenceKind.installment, 'Parcelas'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: 'Custos fixos'),
            Expanded(
              child: c.loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      children: [
                        CommittedHero(controller: c, monthIncomeCents: widget.monthIncomeCents),
                        const SizedBox(height: 18),
                        ChargeCalendar(items: c.items),
                        if (c.items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 28),
                            child: Text(
                              'Nenhum custo fixo ainda.',
                              style: context.text.bodyM.copyWith(
                                color: context.palette.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        for (final (kind, title) in sections)
                          if (c.byKind(kind).isNotEmpty) ...[
                            const SizedBox(height: 22),
                            SectionLabel(title),
                            const SizedBox(height: 6),
                            for (final item in c.byKind(kind)) RecurrenceTile(item: item),
                          ],
                        const SizedBox(height: 28),
                        const RecurrencesVoiceHint(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
