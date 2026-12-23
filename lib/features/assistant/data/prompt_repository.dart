import 'package:clt/features/assistant/models/prompt_templates.dart';

abstract interface class PromptRepository {
  Future<PromptTemplates> prompts();

  Future<void> setPrompts({String? system, String? input, String? output});
}
