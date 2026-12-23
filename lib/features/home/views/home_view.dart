import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/features/voice/controllers/voice_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/views/confirm_entry_sheet.dart';
import 'package:clt/features/entries/views/manual_entry_view.dart';
import 'package:clt/features/history/views/history_view.dart';
import 'package:clt/features/investments/views/investments_view.dart';
import 'package:clt/features/recurrences/views/recurrences_view.dart';
import 'package:clt/features/assistant/views/api_key_view.dart';
import 'package:clt/features/settings/views/settings_view.dart';
import 'package:clt/features/home/views/category_summary_view.dart';
import 'package:clt/features/voice/views/voice_view.dart';
import 'package:clt/core/widgets/bottom_nav.dart';
import 'package:clt/features/entries/views/widgets/entry_tile.dart';
import 'package:clt/features/voice/views/widgets/mic_button.dart';
import 'package:clt/features/home/views/widgets/spend_card.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/voice/controllers/voice_state.dart';
import 'package:clt/features/home/views/widgets/home_header.dart';
import 'package:clt/features/home/views/widgets/balance_hero.dart';
import 'package:clt/features/home/views/widgets/summary_cards.dart';
import 'package:clt/features/home/views/widgets/home_empty_state.dart';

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
              HomeHeader(home: home),
              const SizedBox(height: 18),
              BalanceHero(home: home),
              const SizedBox(height: 18),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: FixedCostsCard(home: home)),
                    const SizedBox(width: 12),
                    Expanded(child: ReserveCard(home: home)),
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
                HomeEmptyState(month: home.month)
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

  static Future<void> openFixedCosts(BuildContext context) {
    final home = context.read<HomeController>();
    return RecurrencesView.open(
      context,
      monthIncomeCents: home.isCurrentMonth ? home.incomeTotalCents : 0,
    );
  }

  static void _go(BuildContext context, NavItem item) {
    switch (item) {
      case NavItem.home:
        break;
      case NavItem.fixed:
        openFixedCosts(context);
      case NavItem.reserve:
        InvestmentsView.open(context);
      case NavItem.settings:
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsView()));
    }
  }

  static Future<void> _openVoice(BuildContext context, {required bool hold}) async {
    final voice = context.read<VoiceController>();
    if (voice.flowOpen) return;
    voice.flowOpen = true;
    try {
      await _runVoice(context, hold: hold);
    } finally {
      voice.flowOpen = false;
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
        final manual = EntryDraft.manual(Dates.today())..transcript = said.isEmpty ? null : said;
        await ManualEntryView.open(context, manual);
      case VoiceResult.apiKey:
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ApiKeyView()));
      default:
        break;
    }
  }
}
