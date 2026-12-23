import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/entries/views/widgets/confirm_rows.dart';

class CancelFixedBody extends StatefulWidget {
  const CancelFixedBody({super.key, required this.controller});
  final EntryFormController controller;

  @override
  State<CancelFixedBody> createState() => _CancelFixedBodyState();
}

class _CancelFixedBodyState extends State<CancelFixedBody> {
  late bool _showAll = widget.controller.selectedFixed == null;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final p = context.palette;
    if (c.fixedOptions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Você não tem custos fixos ativos para cancelar.',
          style: context.text.bodyM.copyWith(color: p.textSecondary),
          textAlign: TextAlign.center,
        ),
      );
    }
    final notFound = c.selectedFixed == null && c.draft.fixedName != null;
    final shown = _showAll ? c.fixedOptions : [c.selectedFixed!];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notFound)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Não achei “${c.draft.fixedName}”. Toque no que quer cancelar:',
              style: context.text.bodyM.copyWith(color: p.alertText),
            ),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: ListView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: shown.length,
            itemBuilder: (_, i) {
              final r = shown[i];
              final selected = r.id == c.draft.recurrenceId;
              return InkWell(
                onTap: () => c.selectFixed(r.id!),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.divider)),
                  ),
                  child: Row(
                    children: [
                      CategoryIcon(icon: r.categoryIcon, slug: r.categorySlug, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.description,
                              style: confirmValueStyle(context),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${r.kind.label} · ${Money.format(r.amountCents)} todo dia ${r.billingDay}',
                              style: context.text.bodyM.copyWith(color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: selected ? p.ink : p.textMuted,
                        semanticLabel: selected ? 'Selecionado' : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (!_showAll && c.fixedOptions.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: LinkText(
              'Não é esse? Escolher outro',
              onTap: () => setState(() => _showAll = true),
            ),
          ),
        const SizedBox(height: 12),
        const InfoBox(
          icon: Icons.event_busy_outlined,
          child: Text(
            'Para de lançar a partir do mês que vem. O que já foi lançado continua no histórico.',
          ),
        ),
      ],
    );
  }
}
