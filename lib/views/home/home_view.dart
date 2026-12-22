import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../controllers/voice_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../entry/confirm_entry_sheet.dart';
import '../history/history_view.dart';
import '../investments/investments_view.dart';
import '../recurrences/recurrences_view.dart';
import '../settings/api_key_view.dart';
import '../settings/settings_view.dart';
import '../summary/category_summary_view.dart';
import '../voice/voice_sheet.dart';
import 'salary_sheet.dart';
import '../widgets/category_chart.dart';
import '../widgets/category_icon.dart';
import '../widgets/clt_logo.dart';
import '../widgets/entry_tile.dart';
import '../widgets/glass_card.dart';
import '../widgets/mic_button.dart';

/// Início: saldo do mês, resumo por categoria, últimos lançamentos e botão de voz (RF-08).
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeController>();
    final listening = context.select<VoiceController, bool>((v) => v.state == VoiceState.listening);

    return Scaffold(
      appBar: _HomeAppBar(home: home),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          onRefresh: home.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
            children: [
              _SummaryCard(home: home),
              if (home.byCategory.isNotEmpty) ...[
                const SizedBox(height: 28),
                _CategoryBreakdown(home: home),
              ],
              const SizedBox(height: 28),
              _EntriesHeader(home: home),
              const SizedBox(height: 8),
              if (!home.loading && home.entries.isEmpty)
                const _EmptyState()
              else
                for (final e in home.latest)
                  EntryTile(
                    entry: e,
                    onTap: () => ConfirmEntrySheet.show(context, EntryDraft.fromEntry(e)),
                    onDelete: () => home.delete(e.id!),
                  ),
              if (home.entries.length > HomeController.latestCount)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextButton(
                    onPressed: () => HistoryView.open(context, month: home.month),
                    child: Text('Ver todos os ${home.entries.length} lançamentos'),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Investimentos',
                icon: const Icon(Icons.savings_rounded),
                color: context.palette.textSecondary,
                iconSize: 26,
                onPressed: () => InvestmentsView.open(context),
              ),
              const Spacer(),
              MicButton(
                listening: listening,
                onHoldStart: () => _openVoice(context, hold: true),
                onHoldEnd: () => context.read<VoiceController>().stopAndParse(),
                onTap: () => _openVoice(context, hold: false),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Lançar manualmente',
                icon: const Icon(Icons.add_rounded),
                color: context.palette.textSecondary,
                iconSize: 28,
                onPressed: () => ConfirmEntrySheet.show(context, EntryDraft.manual(Dates.today())),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _voiceOpen = false;

  /// Fluxo de voz: checa chave e internet, grava, interpreta e confirma no mesmo card (RF-02).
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
        messenger.showSnackBar(const SnackBar(content: Text('Sem conexão: lance manualmente')));
        await ConfirmEntrySheet.show(context, EntryDraft.manual(Dates.today()));
        return;
      case VoicePrecheck.ok:
        break;
    }
    if (!context.mounted) return;

    voice.start(hold: hold);
    final result = await showModalBottomSheet<VoiceSheetAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => const VoiceSheet(),
    );
    if (!context.mounted) return;

    final said = voice.transcript.trim();
    final draft = voice.draft;
    voice.reset();
    if (result == VoiceSheetAction.saved && draft != null) {
      ConfirmEntrySheet.notifySaved(context, draft);
    } else if (result == VoiceSheetAction.manual) {
      // Mantém o que foi dito como referência no lançamento manual (RF-11).
      final draft = EntryDraft.manual(Dates.today())..transcript = said.isEmpty ? null : said;
      await ConfirmEntrySheet.show(context, draft);
    } else if (result == VoiceSheetAction.apiKey) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ApiKeyView()));
    }
  }
}

/// AppBar da tela inicial: moeda, seletor de mês, tema e ajustes.
class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar({required this.home});
  final HomeController home;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return AppBar(
      leadingWidth: 48,
      leading: const Padding(
        padding: EdgeInsets.only(left: 16),
        child: Center(child: CltSymbol(size: 28)),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          IconButton(
            tooltip: 'Mês anterior',
            onPressed: home.previousMonth,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          // Diminui a fonte em vez de cortar o nome do mês em telas estreitas.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(Dates.monthLabel(home.month), style: context.text.h3, maxLines: 1),
            ),
          ),
          IconButton(
            tooltip: 'Próximo mês',
            onPressed: home.isCurrentMonth ? null : home.nextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: theme.isDark ? 'Usar tema claro' : 'Usar tema escuro',
          onPressed: theme.toggle,
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) => RotationTransition(
              turns: Tween(begin: 0.75, end: 1.0).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Icon(
              theme.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              key: ValueKey(theme.isDark),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Ajustes',
          icon: const Icon(Icons.tune_rounded),
          onPressed: () =>
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsView())),
        ),
        const SizedBox(width: 6),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final s = home.summary;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saldo do mês', style: context.text.bodyS),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(Money.format(s.balanceCents), style: context.text.moneyXL),
          ),
          const SizedBox(height: 14),
          _SalaryRow(home: home),
          if (s.incomeCents > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Outras entradas',
                      style: context.text.bodyS.copyWith(
                        fontSize: 12,
                        color: context.palette.textMuted,
                      ),
                    ),
                  ),
                  MoneyText(
                    '+ ${Money.formatPlain(s.incomeCents)}',
                    isExpense: false,
                    style: AppText.moneyS,
                  ),
                ],
              ),
            ),
          if (s.reserveCents != 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.reserveCents > 0 ? 'Guardado na reserva' : 'Retirado da reserva',
                      style: context.text.bodyS.copyWith(
                        fontSize: 12,
                        color: context.palette.textMuted,
                      ),
                    ),
                  ),
                  MoneyText(
                    '${s.reserveCents > 0 ? '−' : '+'} ${Money.formatPlain(s.reserveCents.abs())}',
                    isExpense: s.reserveCents > 0,
                    style: AppText.moneyS,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Pill(
                  label: 'Custos fixos',
                  value: '− ${Money.formatPlain(home.fixedCostsCents)}',
                  isExpense: true,
                  onTap: () => RecurrencesView.open(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Pill(
                  label: 'Saídas',
                  value: '− ${Money.formatPlain(s.expenseCents)}',
                  isExpense: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Salário do mês exibido. Sem salário (mês novo), convida a informar.
class _SalaryRow extends StatelessWidget {
  const _SalaryRow({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final salary = home.summary.salaryCents;
    final month = Dates.monthLabel(home.month).split(' ').first.toLowerCase();
    return Material(
      color: p.shade,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => SalarySheet.show(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Icon(
                Icons.payments_rounded,
                size: 20,
                color: salary == null ? p.accentText : p.income,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: salary == null
                    ? Text(
                        'Informar salário de $month',
                        style: context.text.bodyM.copyWith(
                          color: p.accentText,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Salário de $month',
                            style: context.text.bodyS.copyWith(fontSize: 12, color: p.textMuted),
                          ),
                          MoneyText(
                            '+ ${Money.formatPlain(salary)}',
                            isExpense: false,
                            style: AppText.moneyM,
                          ),
                        ],
                      ),
              ),
              Icon(
                salary == null ? Icons.chevron_right_rounded : Icons.edit_rounded,
                size: 18,
                color: p.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.value, required this.isExpense, this.onTap});
  final String label;
  final String value;
  final bool isExpense;

  /// Com toque, a pílula ganha uma seta (ex.: Custos fixos abre a tela deles).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.palette.shade,
    borderRadius: BorderRadius.circular(14),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: context.text.bodyS.copyWith(
                      fontSize: 12,
                      color: context.palette.textMuted,
                    ),
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded, size: 16, color: context.palette.textMuted),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MoneyText(value, isExpense: isExpense, style: AppText.moneyM),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Gráfico "onde mais gastei": 5 maiores categorias e o resto em "Outras".
class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.home});
  final HomeController home;

  void _openAll(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CategorySummaryView()));

  @override
  Widget build(BuildContext context) {
    final hasMore = home.otherCategoriesCount > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Gastos por categoria', style: context.text.h3)),
            if (hasMore)
              TextButton(onPressed: () => _openAll(context), child: const Text('Ver todas')),
          ],
        ),
        const SizedBox(height: 4),
        TopCategoryHeadline(top: home.byCategory.first, totalCents: home.expenseTotalCents),
        const SizedBox(height: 10),
        CategoryChart(
          totals: home.topCategories,
          totalCents: home.expenseTotalCents,
          otherCents: home.otherCategoriesCents,
          otherCount: home.otherCategoriesCount,
          onTapCategory: (c) =>
              HistoryView.open(context, month: home.month, categoryId: c.categoryId),
          onTapOther: () => _openAll(context),
        ),
      ],
    );
  }
}

class _EntriesHeader extends StatelessWidget {
  const _EntriesHeader({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text('Lançamentos', style: context.text.h3)),
      if (home.entries.isNotEmpty)
        TextButton(
          onPressed: () => HistoryView.open(context, month: home.month),
          child: const Text('Histórico'),
        ),
    ],
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        CltSymbol(size: 44, color: context.palette.textMuted),
        const SizedBox(height: 12),
        Text(
          'Nenhum lançamento neste mês.\nSegure o microfone e fale um gasto.',
          style: context.text.bodyS,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
