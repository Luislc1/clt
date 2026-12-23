import 'package:flutter/foundation.dart';

import 'package:clt/features/assistant/data/prompt_repository.dart';
import 'package:clt/features/assistant/models/prompt_templates.dart';

class PromptController extends ChangeNotifier {
  PromptController(this._prompts);

  final PromptRepository _prompts;

  PromptTemplates prompts = PromptTemplates.none;

  Future<void> load() async {
    prompts = await _prompts.prompts();
    notifyListeners();
  }

  Future<void> save({required String system, required String input, required String output}) async {
    await _prompts.setPrompts(system: system, input: input, output: output);
    await load();
  }
}
