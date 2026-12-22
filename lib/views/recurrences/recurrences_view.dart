import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/recurrences_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/enums.dart';
import '../../models/recurrence.dart';
import '../widgets/category_icon.dart';
import '../widgets/ui.dart';

/// Custos fixos (mídia kit v2, "05 Custos fixos"): quanto está comprometido por mês, o
/// calendário com os dias de cobrança e as contas, assinaturas e parcelas (RF-06).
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
                        _CommittedHero(controller: c),
                        const SizedBox(height: 18),
                        _ChargeCalendar(items: c.items),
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
                            for (final item in c.byKind(kind)) _RecurrenceTile(item: item),
                          ],
                        const SizedBox(height: 28),
                        const _VoiceHint(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Comprometido por mês": o total em violeta, com quanto isso pesa no que entrou.
class _CommittedHero extends StatelessWidget {
  const _CommittedHero({required this.controller});
  final RecurrencesController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final home = context.watch<HomeController>();
    final total = controller.monthlyTotalCents;
    final count = controller.items.length;
    final income = home.isCurrentMonth ? home.incomeTotalCents : 0;
    final parts = [
      if (income > 0 && total > 0)
        '${(total * 100 / income).round()}% do que entrou em ${Dates.monthName(Dates.today())}',
      '$count ${count == 1 ? 'cobrança' : 'cobranças'}',
    ];
    return Container(
      decoration: BoxDecoration(color: p.fixedHero, borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: HeroRings(
        color: p.onHero.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Comprometido por mês',
                style: AppText.bodyL.copyWith(
                  color: p.onHero.withValues(alpha: 0.85),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Money.format(total),
                  style: AppText.moneyHero.copyWith(
                    color: p.onHero,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                parts.join(' · '),
                style: AppText.bodyM.copyWith(color: p.onHero.withValues(alpha: 0.85)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calendário do mês com um ponto na cor da categoria em cada dia de cobrança.
/// Hoje fica em tinta; os dias que já passaram com cobrança ganham o fundo do tom.
class _ChargeCalendar extends StatelessWidget {
  const _ChargeCalendar({required this.items});
  final List<RecurrenceItem> items;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = Dates.today();
    final first = Dates.firstDayOfMonth(today);
    final days = Dates.daysInMonth(today.year, today.month);
    final offset = first.weekday % 7; // domingo primeiro
    final byDay = <int, List<RecurrenceItem>>{};
    for (final i in items) {
      final d = i.chargeThisMonth;
      if (d != null) byDay.putIfAbsent(d.day, () => []).add(i);
    }

    Widget cell(int day) {
      final charges = byDay[day] ?? const <RecurrenceItem>[];
      final isToday = day == today.day;
      final past = day < today.day;
      final tone = charges.isEmpty ? null : p.tone(charges.first.recurrence.categorySlug);
      final fill = isToday ? p.ink : (charges.isNotEmpty && past ? tone!.tint : Colors.transparent);
      final textColor = isToday
          ? p.onInk
          : (day > today.day ? p.textMuted.withValues(alpha: 0.7) : p.textPrimary);
      final names = charges.map((i) => i.recurrence.description).join(', ');
      return Semantics(
        label: charges.isEmpty ? 'Dia $day' : 'Dia $day: $names',
        excludeSemantics: true,
        child: Container(
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(10)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$day',
                style: AppText.bodyM.copyWith(
                  color: textColor,
                  fontSize: 13.5,
                  fontWeight: isToday || charges.isNotEmpty ? FontWeight.w700 : FontWeight.w500,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final i in charges.take(3))
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: isToday
                              ? AppColors.gold
                              : p.tone(i.recurrence.categorySlug).strong,
                          shape: BoxShape.circle,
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

    final cells = <Widget>[
      for (var i = 0; i < offset; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++) cell(d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    Dates.monthTitle(today),
                    style: context.text.h2.copyWith(fontSize: 15),
                  ),
                ),
                Text('dias de cobrança', style: context.text.bodyS.copyWith(color: p.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final w in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: AppText.bodyS.copyWith(
                        color: p.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var r = 0; r < cells.length; r += 7)
            Row(children: [for (final c in cells.sublist(r, r + 7)) Expanded(child: c)]),
        ],
      ),
    );
  }
}

class _RecurrenceTile extends StatelessWidget {
  const _RecurrenceTile({required this.item});
  final RecurrenceItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = item.recurrence;
    final tone = p.tone(r.categorySlug);
    final installment = r.kind == RecurrenceKind.installment && (r.totalInstallments ?? 0) > 0;
    final detail = installment
        ? [
            if (r.place != null && r.place != r.description) r.place!,
            '${item.charged.clamp(1, r.totalInstallments!)} de ${r.totalInstallments}',
          ].join(' · ')
        : ['todo dia ${r.billingDay}', ?_paymentWord(r.paymentMethod)].join(' · ');

    final (status, statusColor) = _status(p);
    return Semantics(
      button: true,
      hint: 'Editar ou cancelar',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _actions(context, r),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryIcon(icon: r.categoryIcon, slug: r.categorySlug, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.description,
                                style: context.text.h3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                detail,
                                style: context.text.bodyS,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              Money.formatPlain(r.amountCents),
                              style: AppText.moneyM.copyWith(color: p.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              status,
                              style: context.text.caption.copyWith(
                                color: statusColor,
                                fontWeight: statusColor == p.income
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (installment) ...[
                      const SizedBox(height: 8),
                      ThinProgress(
                        value: (item.charged / r.totalInstallments!).clamp(0, 1).toDouble(),
                        color: tone.strong,
                        track: tone.tint,
                        height: 5,
                        semanticsLabel: 'Parcela ${item.charged} de ${r.totalInstallments}',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Lançado" / "Lançado hoje" / "Não lançado" / "dia 15" / "termina em fev.".
  (String, Color) _status(AppPalette p) {
    final r = item.recurrence;
    final d = item.chargeThisMonth;
    // O lançamento do mês foi excluído: avisa em vez de dizer "Lançado".
    if (item.missingThisMonth) return ('Não lançado', p.alertText);
    if (r.kind == RecurrenceKind.installment && item.lastMonth != null) {
      final last = item.lastMonth!;
      final now = Dates.today();
      // O ano só aparece quando o mês final está a quase um ano ou mais.
      final ahead = (last.year - now.year) * 12 + last.month - now.month;
      return (
        'termina em ${Dates.monthShort(last)}.${ahead < 11 ? '' : ' ${last.year}'}',
        p.textSecondary,
      );
    }
    if (d == null) return ('cancelado', p.textMuted);
    if (d == Dates.today()) return ('Lançado hoje', p.income);
    if (item.dueThisMonth) return ('Lançado', p.income);
    return ('dia ${d.day}', p.textSecondary);
  }

  static String? _paymentWord(PaymentMethod? m) => switch (m) {
    PaymentMethod.credit => 'cartão',
    PaymentMethod.debit => 'débito',
    PaymentMethod.pix => 'Pix',
    PaymentMethod.cash => 'dinheiro',
    PaymentMethod.other || null => null,
  };

  Future<void> _actions(BuildContext context, Recurrence r) async {
    final month = Dates.monthName(Dates.today());
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Text(r.description, style: sheet.text.h2),
              ),
              if (item.missingThisMonth)
                ListTile(
                  leading: Icon(Icons.replay_rounded, color: sheet.palette.alertText),
                  title: Text('Lançar em $month'),
                  subtitle: Text(
                    'O lançamento de $month foi excluído e não volta sozinho. '
                    'Lança ${Money.format(r.amountCents)} de novo.',
                  ),
                  onTap: () => Navigator.pop(sheet, 'launch'),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar valor e dia'),
                onTap: () => Navigator.pop(sheet, 'edit'),
              ),
              ListTile(
                leading: Icon(Icons.event_busy_outlined, color: sheet.palette.expense),
                title: Text('Cancelar', style: TextStyle(color: sheet.palette.expense)),
                subtitle: const Text('Deixa de lançar a partir do mês que vem'),
                onTap: () => Navigator.pop(sheet, 'cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'launch':
        await _launch(context, r, month);
      case 'edit':
        await _edit(context, r);
      case 'cancel':
        await _cancel(context, r);
    }
  }

  Future<void> _launch(BuildContext context, Recurrence r, String month) async {
    final messenger = ScaffoldMessenger.of(context);
    final home = context.read<HomeController>();
    final ok = await context.read<RecurrencesController>().launchThisMonth(r);
    await home.load();
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? '${r.description} lançado em $month' : 'Já estava lançado em $month'),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, Recurrence r) async {
    final danger = context.palette.expense;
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
            child: Text('Sim, cancelar', style: TextStyle(color: danger)),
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
    final strong = context.text.bodyM.copyWith(fontWeight: FontWeight.w700);
    return DashedBox(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.mic_none_rounded, color: p.alertText, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: context.text.bodyM.copyWith(color: p.textSecondary, height: 1.4),
                children: [
                  const TextSpan(text: 'Para adicionar, fale: '),
                  TextSpan(text: '“Assinei a Netflix, 55,90 por mês”', style: strong),
                  const TextSpan(text: ' ou '),
                  TextSpan(text: '“Comprei um fone em 5 vezes”', style: strong),
                  const TextSpan(text: '. Para tirar: '),
                  TextSpan(text: '“Cancelei a Netflix”', style: strong),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
