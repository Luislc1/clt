import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/recurrences_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/money.dart';
import '../../models/enums.dart';
import '../../models/recurrence.dart';
import '../widgets/category_icon.dart';
import '../widgets/glass_card.dart';

/// Custos fixos: assinaturas, contas fixas (aluguel, água, luz, internet…) e parcelas (RF-06).
/// Ficam ativos até a pessoa cancelar aqui ou por voz ("cancelei a Netflix").
class RecurrencesView extends StatefulWidget {
  const RecurrencesView({super.key});

  /// Abre a tela e, ao voltar, atualiza a tela inicial (o total pode ter mudado).
  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecurrencesView()));
    if (context.mounted) await context.read<HomeController>().load();
  }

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
    return Scaffold(
      appBar: AppBar(title: const Text('Custos fixos')),
      body: c.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total por mês', style: context.text.bodyS),
                      const SizedBox(height: 6),
                      Text(Money.format(c.monthlyTotalCents), style: context.text.moneyXL),
                      const SizedBox(height: 6),
                      Text(
                        '${c.items.length} ${c.items.length == 1 ? 'item ativo' : 'itens ativos'}',
                        style: context.text.bodyS,
                      ),
                    ],
                  ),
                ),
                if (c.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 32),
                    child: Text(
                      'Nenhum custo fixo ainda.',
                      style: context.text.bodyM.copyWith(color: context.palette.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final kind in [
                  RecurrenceKind.subscription,
                  RecurrenceKind.fixedBill,
                  RecurrenceKind.installment,
                ])
                  if (c.byKind(kind).isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(_sectionTitle(kind), style: context.text.h3),
                    const SizedBox(height: 8),
                    for (final item in c.byKind(kind)) _RecurrenceTile(item: item),
                  ],
                const SizedBox(height: 28),
                const _VoiceHint(),
              ],
            ),
    );
  }

  String _sectionTitle(RecurrenceKind k) => switch (k) {
    RecurrenceKind.subscription => 'Assinaturas',
    RecurrenceKind.fixedBill => 'Contas fixas',
    RecurrenceKind.installment => 'Parcelas',
    RecurrenceKind.none => '',
  };
}

class _RecurrenceTile extends StatelessWidget {
  const _RecurrenceTile({required this.item});
  final RecurrenceItem item;

  @override
  Widget build(BuildContext context) {
    final r = item.recurrence;
    final detail = [
      if (r.place != null && r.place != r.description) r.place!,
      'todo dia ${r.billingDay}',
      if (r.paymentMethod != null) r.paymentMethod!.label,
      if (r.kind == RecurrenceKind.installment && r.totalInstallments != null)
        'parcela ${item.charged}/${r.totalInstallments}',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.palette.divider)),
      ),
      child: Row(
        children: [
          CategoryIcon(icon: r.categoryIcon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.description,
                  style: context.text.bodyM.copyWith(fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(detail, style: context.text.bodyS.copyWith(fontSize: 12)),
                if (r.kind == RecurrenceKind.installment && (r.totalInstallments ?? 0) > 0) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: (item.charged / r.totalInstallments!).clamp(0, 1).toDouble(),
                      minHeight: 4,
                      semanticsLabel: 'Parcela ${item.charged} de ${r.totalInstallments}',
                    ),
                  ),
                ],
              ],
            ),
          ),
          MoneyText('− ${Money.formatPlain(r.amountCents)}', isExpense: true),
          PopupMenuButton<String>(
            tooltip: 'Opções',
            onSelected: (v) => v == 'edit' ? _edit(context, r) : _cancel(context, r),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Editar valor e dia')),
              PopupMenuItem(
                value: 'cancel',
                child: Text('Cancelar', style: TextStyle(color: context.palette.expense)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _cancel(BuildContext context, Recurrence r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Cancelar ${r.description}?'),
        content: const Text(
          'Deixa de lançar a partir do mês que vem. A cobrança deste mês e os lançamentos '
          'já feitos continuam no histórico.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Cancelar recorrência', style: TextStyle(color: context.palette.expense)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<RecurrencesController>().cancel(r.id!);
      if (context.mounted) context.read<HomeController>().load();
    }
  }

  Future<void> _edit(BuildContext context, Recurrence r) async {
    final amount = TextEditingController(text: Money.formatPlain(r.amountCents));
    var day = r.billingDay;
    final result = await showDialog<(int, int)>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: Text(r.description),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: r.kind == RecurrenceKind.installment
                      ? r'Valor da parcela (R$)'
                      : r'Valor por mês (R$)',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: day,
                dropdownColor: context.palette.surface,
                decoration: const InputDecoration(labelText: 'Dia da cobrança'),
                items: [
                  for (var i = 1; i <= 31; i++) DropdownMenuItem(value: i, child: Text('Dia $i')),
                ],
                onChanged: (v) => setState(() => day = v ?? day),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Voltar')),
            TextButton(
              onPressed: () {
                final cents = Money.parse(amount.text);
                if (cents != null) Navigator.pop(c, (cents, day));
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    if (result != null && context.mounted) {
      await context.read<RecurrencesController>().updateAmountAndDay(
        r,
        amountCents: result.$1,
        billingDay: result.$2,
      );
      // O novo dia pode já ter passado neste mês: o lançamento entra na hora.
      if (context.mounted) context.read<HomeController>().load();
    }
  }
}

/// Como adicionar e tirar custos fixos pela voz.
class _VoiceHint extends StatelessWidget {
  const _VoiceHint();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget example(String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('“$text”', style: context.text.bodyS.copyWith(color: p.textPrimary)),
    );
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
                  'Adicione ou tire falando no microfone',
                  style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
                ),
                example('Pago 1.200 de aluguel todo dia 10'),
                example('Assinei a Netflix, 55,90 por mês'),
                example('Cancelei a Netflix'),
                const SizedBox(height: 8),
                Text(
                  'Assinaturas e contas ficam aqui até você cancelar. Parcelas saem sozinhas na última.',
                  style: context.text.bodyS.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
