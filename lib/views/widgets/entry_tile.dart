import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/money.dart';
import '../../models/entry.dart';
import '../../models/enums.dart';
import 'category_icon.dart';

/// Linha de lançamento: toque para editar, arraste para a esquerda para excluir (RF-08, RF-09).
/// "Combustível / Transporte · Posto Shell · parcela 1 de 3 / −66,68".
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onDelete,
    this.divider = false,
  });

  final Entry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  /// Linha fina embaixo (no tema escuro, entre os itens).
  final bool divider;

  /// "Categoria · lugar · parcela 1 de 3" (ou "todo dia 22", "online").
  static String subtitleOf(Entry e) {
    final extra = e.installmentNumber != null && e.totalInstallments != null
        ? 'parcela ${e.installmentNumber} de ${e.totalInstallments}'
        : e.source == EntrySource.recurrence
        ? 'todo dia ${e.date.day}'
        : null;
    final place = e.place?.trim();
    return [
      e.categoryLabel,
      if (place != null && place.isNotEmpty && place != e.description)
        place
      else if (e.channel == Channel.online)
        'online',
      ?extra,
    ].where((s) => s.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isExpense = entry.type == EntryType.expense;
    return Dismissible(
      key: ValueKey('entry-${entry.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: p.alertFill, borderRadius: BorderRadius.circular(18)),
        child: Icon(Icons.delete_outline_rounded, color: p.alertText),
      ),
      confirmDismiss: (_) => confirmDelete(context, entry),
      onDismissed: (_) => onDelete(),
      child: Semantics(
        button: true,
        hint: 'Toque para editar',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: divider
                ? BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.divider)),
                  )
                : null,
            child: Row(
              children: [
                CategoryIcon(icon: entry.categoryIcon, slug: entry.categorySlug, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.description,
                        style: AppText.h3.copyWith(color: p.textPrimary, height: 1.25),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleOf(entry),
                        style: context.text.bodyS.copyWith(height: 1.3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                MoneyText(
                  '${isExpense ? '−' : '+'}${Money.formatPlain(entry.amountCents)}',
                  isExpense: isExpense,
                  style: AppText.moneyM,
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
                ? 'Sai só o lançamento deste mês, e ele não volta sozinho. '
                      'O custo fixo continua em Custos fixos: lá dá para lançar de novo '
                      'ou cancelar de vez.'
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
