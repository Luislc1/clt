import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/entries/models/entry_draft.dart';

abstract interface class ExpenseInterpreter {
  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request);
}
