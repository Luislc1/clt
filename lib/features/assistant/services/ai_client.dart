import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/entries/models/entry_draft.dart';

abstract interface class AiClient {
  AiProvider get provider;

  Future<void> testKey(AiConfig config);

  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request);
}
