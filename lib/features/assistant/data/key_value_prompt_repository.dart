import 'package:clt/core/storage/key_value_store.dart';
import 'package:clt/features/assistant/data/prompt_repository.dart';
import 'package:clt/features/assistant/models/prompt_templates.dart';
import 'package:clt/features/assistant/services/expense_prompt.dart';

class KeyValuePromptRepository implements PromptRepository {
  const KeyValuePromptRepository(this._store);

  final KeyValueStore _store;

  static const systemKey = 'prompt_system';
  static const inputKey = 'prompt_input';
  static const outputKey = 'prompt_output';

  @override
  Future<PromptTemplates> prompts() async => PromptTemplates(
    system: await _store.read(systemKey),
    input: await _store.read(inputKey),
    output: await _store.read(outputKey),
  );

  @override
  Future<void> setPrompts({String? system, String? input, String? output}) async {
    await _put(systemKey, system, ExpensePrompt.defaultSystemTemplate);
    await _put(inputKey, input, ExpensePrompt.defaultInputTemplate);
    await _put(outputKey, output, ExpensePrompt.defaultOutputTemplate);
  }

  Future<void> _put(String key, String? value, String fallback) {
    final text = value?.trim();
    final isDefault = text == null || text.isEmpty || text == fallback.trim();
    return isDefault ? _store.remove(key) : _store.write(key, text);
  }
}
