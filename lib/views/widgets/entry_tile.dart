import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import 'category_icon.dart';

/// Linha de lançamento: toque para editar, arraste para a esquerda para excluir (RF-08, RF-09).
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onDelete,
    this.showDate = true,
  });

  final Entry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  /// No histórico agrupado por dia a data já está no cabeçalho.
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final isExpense = entry.type == EntryType.expense;
    final subtitle = [
      if (entry.place != null && entry.place!.isNotEmpty) entry.place!,
      entry.categoryLabel,
      if (showDate) Dates.toDayMonth(entry.date),
    ].join(' · ');

    return Dismissible(
      key: ValueKey('entry-${entry.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: context.palette.expense.withValues(alpha: 0.15),
        child: Icon(Icons.delete_outline_rounded, color: context.palette.expense),
      ),
      confirmDismiss: (_) => confirmDelete(context, entry),
      onDismissed: (_) => onDelete(),
      child: Semantics(
        button: true,
        hint: 'Toque para editar',
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: context.palette.divider)),
            ),
            child: Row(
              children: [
                CategoryIcon(icon: entry.categoryIcon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.displayTitle,
                              style: context.text.bodyM.copyWith(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (entry.source == EntrySource.recurrence) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.repeat_rounded,
                              size: 14,
                              color: context.palette.textMuted,
                              semanticLabel: 'Recorrente',
                            ),
                          ],
                          if (entry.channel == Channel.online) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.language_rounded,
                              size: 14,
                              color: context.palette.textMuted,
                              semanticLabel: 'Online',
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.text.bodyS.copyWith(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MoneyText(
                  '${isExpense ? '−' : '+'} ${Money.formatPlain(entry.amountCents)}',
                  isExpense: isExpense,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Excluir pede confirmação. Excluir um lançamento de recorrência não cancela a recorrência.
  static Future<bool> confirmDelete(BuildContext context, Entry entry) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Excluir lançamento?'),
          content: Text(
            entry.source == EntrySource.recurrence
                ? 'Só este mês será excluído. A recorrência continua ativa em Fixos do mês.'
                : 'Essa ação não pode ser desfeita.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('Excluir', style: TextStyle(color: context.palette.expense)),
            ),
          ],
        ),
      ) ??
      false;
}
