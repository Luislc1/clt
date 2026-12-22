import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/voice_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../entry/confirm_entry_sheet.dart';
import '../entry/manual_entry_view.dart';
import '../history/history_view.dart';
import '../investments/investments_view.dart';
import '../recurrences/recurrences_view.dart';
import '../settings/api_key_view.dart';
import '../settings/settings_view.dart';
import '../summary/category_summary_view.dart';
import '../voice/voice_view.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/clt_logo.dart';
import '../widgets/entry_tile.dart';
import '../widgets/mic_button.dart';
import '../widgets/spend_card.dart';
import '../widgets/ui.dart';
import 'salary_sheet.dart';

/// Início (mídia kit v2, "01 Início"): o que sobrou no mês em destaque, custos fixos,
/// reserva, para onde foi o dinheiro e os lançamentos do dia. Microfone no centro da barra.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeController>();
    final micState = context.select<VoiceController, MicState>(
      (v) => switch (v.state) {
        VoiceState.listening => MicState.recording,
        VoiceState.processing => MicState.understanding,
        _ => MicState.idle,
      },
    );
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: home.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
            children: [
              _Header(home: home),
              const SizedBox(height: 18),
              _BalanceHero(home: home),
              const SizedBox(height: 18),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _FixedCostsCard(home: home)),
                    const SizedBox(width: 12),
                    Expanded(child: _ReserveCard(home: home)),
                  ],
                ),
              ),
              if (home.byCategory.isNotEmpty) ...[
                const SizedBox(height: 16),
                SpendCard(
                  slices: SpendSlice.from(
                    home.spendTop,
                    otherCents: home.spendOtherCents,
                    otherCount: home.spendOtherCount,
                  ),
                  totalCents: home.expenseTotalCents,
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const CategorySummaryView())),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: Text('Lançamentos', style: context.text.h2)),
                  if (home.entries.isNotEmpty)
                    LinkText(
                      'Ver todos',
                      onTap: () => HistoryView.open(context, month: home.month),
                    ),
                ],
              ),
              if (!home.loading && home.entries.isEmpty)
                _EmptyState(month: home.month)
              else
                for (final g in home.latestByDay) ...[
                  const SizedBox(height: 12),
                  SectionLabel(
                    Dates.compactDay(g.date),
                    trailing: Text(
                      '${g.balanceCents < 0 ? '−' : '+'}${Money.formatPlain(g.balanceCents.abs())}',
                      style: AppText.moneyS.copyWith(color: context.palette.textMuted),
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final e in g.entries)
                    EntryTile(
                      entry: e,
                      divider: dark,
                      onTap: () => ManualEntryView.open(context, EntryDraft.fromEntry(e)),
                      onDelete: () => home.delete(e.id!),
                    ),
                ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        current: NavItem.home,
        onSelect: (item) => _go(context, item),
        mic: MicButton(
          state: micState,
          ringColor: context.palette.navFill,
          onHoldStart: () => _openVoice(context, hold: true),
          onHoldMove: (dx) => context.read<VoiceController>().setHoldDrag(dx),
          onHoldEnd: () => context.read<VoiceController>().releaseHold(),
          onTap: () => _openVoice(context, hold: false),
        ),
      ),
    );
  }

  static void _go(BuildContext context, NavItem item) {
    switch (item) {
      case NavItem.home:
        break;
      case NavItem.fixed:
        RecurrencesView.open(context);
      case NavItem.reserve:
        InvestmentsView.open(context);
      case NavItem.settings:
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsView()));
    }
  }

  static bool _voiceOpen = false;

  /// Fluxo de voz: checa chave e internet, grava, interpreta e confirma (RF-02).
  static Future<void> _openVoice(BuildContext context, {required bool hold}) async {
    if (_voiceOpen) return;
    _voiceOpen = true;
    try {
      await _runVoice(context, hold: hold);
    } finally {
      _voiceOpen = false;
    }
  }

  static Future<void> _runVoice(BuildContext context, {required bool hold}) async {
    final voice = context.read<VoiceController>();
    final messenger = ScaffoldMessenger.of(context);

    switch (await voice.precheck()) {
      case VoicePrecheck.noKey:
        if (!context.mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Configure a chave da IA para lançar por voz.')),
        );
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ApiKeyView()));
        return;
      case VoicePrecheck.offline:
        if (!context.mounted) return;
        messenger.showSnackBar(const SnackBar(content: Text('Sem conexão: lance digitando')));
        await ManualEntryView.open(context, EntryDraft.manual(Dates.today()));
        return;
      case VoicePrecheck.ok:
        break;
    }
    if (!context.mounted) return;

    voice.start(hold: hold);
    final result = await VoiceView.open(context);
    if (!context.mounted) return;

    final said = voice.transcript.trim();
    final draft = voice.draft;
    voice.reset();
    switch (result) {
      case VoiceResult.saved when draft != null:
        ConfirmEntrySheet.notifySaved(context, draft);
      case VoiceResult.manual:
        // Mantém o que foi dito como referência no lançamento digitado (RF-11).
        final manual = EntryDraft.manual(Dates.today())..transcript = said.isEmpty ? null : said;
        await ManualEntryView.open(context, manual);
      case VoiceResult.apiKey:
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ApiKeyView()));
      default:
        break;
    }
  }
}

/// Moeda, "Boa tarde, Luis", o mês (toque para escolher) e o "+".
class _Header extends StatelessWidget {
  const _Header({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = context.select<SettingsController, String?>((s) => s.userName);
    final greeting = greetingFor(DateTime.now());
    return Row(
      children: [
        const CltSymbol(size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name == null ? greeting : '$greeting, $name',
                style: AppText.bodyM.copyWith(color: p.textSecondary, height: 1.2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Semantics(
                button: true,
                hint: 'Escolher o mês',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _pickMonth(context, home),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(Dates.monthTitle(home.month), style: context.text.title),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down_rounded, color: p.textPrimary, size: 22),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Lançar digitando',
          onPressed: () => ManualEntryView.open(context, EntryDraft.manual(Dates.today())),
        ),
      ],
    );
  }

  /// Os últimos 12 meses, para ver um mês passado.
  static Future<void> _pickMonth(BuildContext context, HomeController home) {
    final current = Dates.firstDayOfMonth(Dates.today());
    final months = [for (var i = 0; i < 12; i++) Dates.addMonths(current, -i)];
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mês', style: sheet.text.h2),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final m in months)
                    ChoiceChip(
                      label: Text(Dates.monthTitle(m)),
                      selected: Dates.refMonth(m) == Dates.refMonth(home.month),
                      onSelected: (_) {
                        Navigator.of(sheet).pop();
                        home.setMonth(m);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O número da tela: quanto sobrou no mês, com Entrou, Saiu e Guardou embaixo.
class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = home.summary;
    final balance = s.balanceCents;
    final monthName = Dates.monthName(home.month);
    final comparison = home.expenseComparison;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final Widget? pill = s.salaryCents == null && home.isCurrentMonth
        ? _HeroPill(
            icon: Icons.add_rounded,
            text: 'Informar salário de $monthName',
            onTap: () => SalarySheet.show(context),
          )
        : comparison == null
        ? null
        : _HeroPill(
            icon: comparison.less ? Icons.trending_down_rounded : Icons.trending_up_rounded,
            text:
                'Você gastou ${comparison.percent}% ${comparison.less ? 'menos' : 'mais'} '
                'que em ${Dates.monthName(Dates.addMonths(home.month, -1))}',
          );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.heroTop, p.heroBottom],
        ),
        border: dark ? Border.all(color: p.heroMiniBorder) : null,
        boxShadow: [
          BoxShadow(
            color: dark ? Colors.black : AppColors.gold.withValues(alpha: 0.32),
            blurRadius: 30,
            spreadRadius: -6,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: HeroRings(
        color: p.heroRing,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                balance < 0 ? 'Faltou em $monthName' : 'Sobrou em $monthName',
                style: AppText.bodyL.copyWith(
                  fontSize: 14,
                  color: p.heroLabel,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${balance < 0 ? '−' : ''}${Money.format(balance.abs())}',
                  style: AppText.moneyHero.copyWith(color: p.heroText),
                ),
              ),
              if (pill != null) ...[const SizedBox(height: 10), pill],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Entrou',
                      value: '+${Money.formatShort(home.incomeTotalCents)}',
                      color: p.income,
                      onTap: () => SalarySheet.show(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Saiu',
                      value: '−${Money.formatShort(s.expenseCents)}',
                      color: p.expense,
                      onTap: () => HistoryView.open(context, month: home.month),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      label: 'Guardou',
                      value: Money.formatShort(s.reserveCents.abs()),
                      color: p.heroText,
                      onTap: () => InvestmentsView.open(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.text, this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: onTap != null,
      child: Material(
        color: p.heroPill,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: p.heroLabel),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    text,
                    style: AppText.bodyS.copyWith(
                      color: p.heroLabel,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrou / Saiu / Guardou: valores sem "R$" (o "R$" fica no número grande).
class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.heroMini,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.heroMiniBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption.copyWith(color: p.textSecondary)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: AppText.moneyM.copyWith(fontSize: 13, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cartão pequeno: ícone com o tom, rótulo, valor e uma linha embaixo.
class _SmallCard extends StatelessWidget {
  const _SmallCard({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    required this.footer,
    required this.onTap,
  });

  final IconData icon;
  final CategoryTone tone;
  final String label;
  final Widget value;
  final Widget footer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon: icon, background: tone.tint, foreground: tone.icon, size: 36),
        const SizedBox(height: 12),
        Text(label, style: AppText.bodyS.copyWith(color: context.palette.textSecondary)),
        const SizedBox(height: 1),
        value,
        const Spacer(),
        const SizedBox(height: 8),
        footer,
      ],
    ),
  );
}

class _FixedCostsCard extends StatelessWidget {
  const _FixedCostsCard({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = p.tone('moradia');
    final next = home.nextCharge;
    final missing = home.missingFixed.length;
    // Custo fixo cujo lançamento do mês foi excluído: conta em "Custos fixos", mas não em
    // "Saiu". Avisa aqui, e em Custos fixos dá para lançar de novo.
    final (footer, footerColor) = missing > 0
        ? (
            missing == 1
                ? '${home.missingFixed.first.description} não lançado em '
                      '${Dates.monthName(home.month)}'
                : '$missing não lançados em ${Dates.monthName(home.month)}',
            p.alertText,
          )
        : next == null
        ? ('Nenhum ainda', p.textMuted)
        : ('Próximo: ${next.recurrence.description}, dia ${next.date.day}', tone.icon);
    return _SmallCard(
      icon: Icons.calendar_today_outlined,
      tone: tone,
      label: 'Custos fixos',
      onTap: () => RecurrencesView.open(context),
      value: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            text: Money.formatPlain(home.fixedCostsCents),
            style: AppText.moneyL.copyWith(color: p.textPrimary),
            children: [
              TextSpan(
                text: '/mês',
                style: AppText.moneyS.copyWith(fontSize: 10, color: p.textMuted),
              ),
            ],
          ),
        ),
      ),
      footer: Text(
        footer,
        style: AppText.caption.copyWith(color: footerColor, fontWeight: FontWeight.w600),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _ReserveCard extends StatelessWidget {
  const _ReserveCard({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = p.tone('mercado');
    final months = home.reserveMonths;
    final progress = home.reserveProgress;
    return _SmallCard(
      icon: Icons.savings_outlined,
      tone: tone,
      label: 'Reserva',
      onTap: () => InvestmentsView.open(context),
      value: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          months == null ? Money.formatShort(home.reserveTotalCents) : monthsLabel(months),
          style: AppText.moneyL.copyWith(color: p.textPrimary),
        ),
      ),
      footer: progress == null
          ? Text(
              home.reserveTotalCents > 0 ? 'Guardado' : 'Toque para guardar',
              style: AppText.caption.copyWith(color: p.textMuted, fontWeight: FontWeight.w600),
            )
          : Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ThinProgress(
                value: progress,
                color: tone.strong,
                track: p.surfaceRaised,
                semanticsLabel: 'Meta de 6 meses da reserva',
              ),
            ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.month});
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DashedBox(
        child: Row(
          children: [
            CltSymbol(size: 40, color: p.textMuted),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nada lançado em ${Dates.monthName(month)}',
                    style: context.text.bodyM.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Segure o microfone e fale: “gastei 45 no posto”.',
                    style: context.text.bodyM.copyWith(color: p.textSecondary),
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
