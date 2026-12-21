import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/voice_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry_draft.dart';
import '../entry/entry_form_view.dart';
import '../history/history_view.dart';
import '../recurrences/recurrences_view.dart';
import '../settings/api_key_view.dart';
import '../settings/settings_view.dart';
import '../summary/category_summary_view.dart';
import '../voice/voice_sheet.dart';
import '../widgets/category_bar.dart';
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
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: home.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
            children: [
              _Header(home: home),
              const SizedBox(height: 20),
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
                    onTap: () => EntryFormView.open(context, EntryDraft.fromEntry(e)),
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
                tooltip: 'Fixos do mês',
                icon: const Icon(Icons.event_repeat_rounded),
                color: AppColors.textSecondary,
                iconSize: 26,
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const RecurrencesView())),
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
                color: AppColors.textSecondary,
                iconSize: 28,
                onPressed: () => EntryFormView.open(context, EntryDraft.manual(Dates.today())),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _voiceOpen = false;

  /// Fluxo de voz: checa chave e internet, grava, interpreta e abre a confirmação (RF-02).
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
        await EntryFormView.open(context, EntryDraft.manual(Dates.today()));
        return;
      case VoicePrecheck.ok:
        break;
    }
    if (!context.mounted) return;

    voice.start(hold: hold);
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => const VoiceSheet(),
    );
    if (!context.mounted) return;

    if (result is EntryDraft) {
      final saved = await EntryFormView.open(context, result);
      voice.reset();
      // "Corrigir" na confirmação: grava de novo.
      if (saved == false && context.mounted) return _runVoice(context, hold: false);
      return;
    }
    final said = voice.transcript.trim();
    voice.reset();
    if (result == VoiceSheetAction.manual) {
      // Mantém o que foi dito como referência no lançamento manual (RF-11).
      final draft = EntryDraft.manual(Dates.today())..transcript = said.isEmpty ? null : said;
      await EntryFormView.open(context, draft);
    } else if (result == VoiceSheetAction.apiKey) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ApiKeyView()));
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const CltSymbol(size: 30),
      const SizedBox(width: 4),
      IconButton(
        tooltip: 'Mês anterior',
        onPressed: home.previousMonth,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Expanded(
        child: Text(
          Dates.monthLabel(home.month),
          style: AppText.h3,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      IconButton(
        tooltip: 'Próximo mês',
        onPressed: home.isCurrentMonth ? null : home.nextMonth,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
      IconButton(
        tooltip: 'Ajustes',
        icon: const Icon(Icons.tune_rounded),
        onPressed: () =>
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsView())),
      ),
    ],
  );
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
          const Text('Saldo do mês', style: AppText.bodyS),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(Money.format(s.balanceCents), style: AppText.moneyXL),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _Pill(
                  label: 'Entradas',
                  value: '+ ${Money.formatPlain(s.incomeCents)}',
                  isExpense: false,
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

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.value, required this.isExpense});
  final String label;
  final String value;
  final bool isExpense;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppColors.shade, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.bodyS.copyWith(fontSize: 12, color: AppColors.textMuted)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(value, isExpense: isExpense, style: AppText.moneyM),
        ),
      ],
    ),
  );
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.home});
  final HomeController home;

  static const _shown = 5;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: Text('Por categoria', style: AppText.h3)),
            if (home.byCategory.length > _shown)
              TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const CategorySummaryView())),
                child: const Text('Ver todas'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (final c in home.byCategory.take(_shown))
          CategoryBar(
            total: c,
            percent: home.percentOf(c),
            onTap: () => HistoryView.open(context, month: home.month, categoryId: c.categoryId),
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
      const Expanded(child: Text('Lançamentos', style: AppText.h3)),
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
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        CltSymbol(size: 44, color: AppColors.textMuted),
        SizedBox(height: 12),
        Text(
          'Nenhum lançamento neste mês.\nSegure o microfone e fale um gasto.',
          style: AppText.bodyS,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
