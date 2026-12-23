import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/widgets/app_message.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/backup/controllers/backup_controller.dart';
import 'package:clt/features/backup/models/backup.dart';
import 'package:clt/features/backup/models/backup_exception.dart';

class BackupSection extends StatelessWidget {
  const BackupSection({super.key, required this.onImported});

  final Future<void> Function() onImported;

  Future<void> _export(BuildContext context, BackupController backup) async {
    try {
      if (await backup.export() && context.mounted) showAppMessage(context, 'Backup salvo');
    } on BackupException catch (e) {
      if (context.mounted) showAppMessage(context, e.message);
    }
  }

  Future<void> _import(BuildContext context, BackupController backup) async {
    try {
      final file = await backup.pick();
      if (file == null || !context.mounted) return;
      if (await _confirm(context, file) != true || !context.mounted) return;
      await backup.restore(file);
    } on BackupException catch (e) {
      if (context.mounted) showAppMessage(context, e.message);
      return;
    }
    await onImported();
    if (context.mounted) showAppMessage(context, 'Backup importado');
  }

  Future<bool?> _confirm(BuildContext context, Backup backup) {
    final danger = context.palette.expense;
    return showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Substituir os dados?'),
        content: Text(
          'Backup de ${Dates.toBr(backup.exportedAt.toLocal())}: ${backup.summary}.\n\n'
          'Tudo o que está neste aparelho será trocado pelo que está no arquivo. '
          'Para guardar os dados atuais, exporte um backup antes.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Voltar')),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text('Substituir', style: TextStyle(color: danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backup = context.watch<BackupController>();
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Seus dados'),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconTile(
                    icon: Icons.inventory_2_outlined,
                    background: palette.surfaceRaised,
                    foreground: palette.textPrimary,
                    size: 38,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Backup', style: context.text.h3),
                        const SizedBox(height: 2),
                        Text(
                          'Lançamentos, custos fixos, reserva, salários e ajustes '
                          'num arquivo. A chave da IA não vai junto.',
                          style: context.text.bodyM.copyWith(color: palette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: backup.busy ? null : () => _export(context, backup),
                      icon: const Icon(Icons.upload_rounded),
                      label: const Text('Exportar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: backup.busy ? null : () => _import(context, backup),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Importar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
