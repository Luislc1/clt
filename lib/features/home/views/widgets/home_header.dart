import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/views/manual_entry_view.dart';
import 'package:clt/core/widgets/clt_logo.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/settings/controllers/profile_controller.dart';
import 'package:clt/core/utils/labels.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.home});
  final HomeController home;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = context.select<ProfileController, String?>((s) => s.userName);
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
