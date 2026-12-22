import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../services/expense_prompt.dart';

/// Prompt do agente: instruções, entrada e formato da resposta, editáveis (RF-14).
/// Cada texto tem "Restaurar padrão". Vazio ou igual ao padrão = padrão.
class PromptSettingsView extends StatefulWidget {
  const PromptSettingsView({super.key});

  @override
  State<PromptSettingsView> createState() => _PromptSettingsViewState();
}

class _PromptSettingsViewState extends State<PromptSettingsView> {
  late final TextEditingController _system;
  late final TextEditingController _input;
  late final TextEditingController _output;

  @override
  void initState() {
    super.initState();
    final p = context.read<SettingsController>().prompts;
    _system = TextEditingController(text: p.system ?? ExpensePrompt.defaultSystemTemplate);
    _input = TextEditingController(text: p.input ?? ExpensePrompt.defaultInputTemplate);
    _output = TextEditingController(text: p.output ?? ExpensePrompt.defaultOutputTemplate);
  }

  @override
  void dispose() {
    _system.dispose();
    _input.dispose();
    _output.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await context.read<SettingsController>().savePrompts(
      system: _system.text,
      input: _input.text,
      output: _output.text,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Prompt salvo')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prompt do agente'),
        actions: [TextButton(onPressed: _save, child: const Text('Salvar'))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Mude como a IA entende suas falas. Os {marcadores} são trocados pelo app a cada '
            'fala. Se algo parar de funcionar, toque em “Restaurar padrão”.',
            style: context.text.bodyS,
          ),
          const SizedBox(height: 20),
          _PromptField(
            title: 'Instruções',
            help: '{hoje}, {dia_semana}, {categorias} e {custos_fixos}.',
            controller: _system,
            fallback: ExpensePrompt.defaultSystemTemplate,
            minLines: 8,
          ),
          _PromptField(
            title: 'Entrada',
            help: '{frase} é o que você falou. {hoje} é a data.',
            controller: _input,
            fallback: ExpensePrompt.defaultInputTemplate,
            minLines: 2,
          ),
          _PromptField(
            title: 'Formato da resposta',
            help:
                '{campos} e {slugs}. Personalizado, o app deixa de impor o formato: mantenha '
                'um JSON com os mesmos campos (acao, tipo, valor_total, categoria…).',
            controller: _output,
            fallback: ExpensePrompt.defaultOutputTemplate,
            minLines: 3,
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _save, child: const Text('Salvar')),
        ],
      ),
    );
  }
}

class _PromptField extends StatelessWidget {
  const _PromptField({
    required this.title,
    required this.help,
    required this.controller,
    required this.fallback,
    required this.minLines,
  });

  final String title;
  final String help;
  final TextEditingController controller;
  final String fallback;
  final int minLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: context.text.h3)),
              ValueListenableBuilder(
                valueListenable: controller,
                builder: (_, value, _) => TextButton(
                  onPressed: value.text.trim() == fallback.trim()
                      ? null
                      : () => controller.text = fallback,
                  child: const Text('Restaurar padrão'),
                ),
              ),
            ],
          ),
          Text('Marcadores: $help', style: context.text.bodyS.copyWith(fontSize: 12)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            minLines: minLines,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            style: AppText.moneyS.copyWith(
              color: context.palette.textPrimary,
              fontSize: 13,
              height: 1.45,
            ),
            decoration: const InputDecoration(alignLabelWithHint: true),
          ),
        ],
      ),
    );
  }
}
