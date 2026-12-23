import 'dart:async';

import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/assistant/services/expense_interpreter.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';

class FakeExpenseInterpreter implements ExpenseInterpreter {
  EntryDraft? result;
  Object? error;
  Completer<void>? pending;
  final requests = <ExpenseRequest>[];

  @override
  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request) async {
    requests.add(request);
    if (pending case final pending?) await pending.future;
    if (error case final error?) throw error;
    return result ??
        EntryDraft(
          amountCents: 4500,
          categorySlug: 'transporte',
          source: EntrySource.voice,
          transcript: request.transcript,
        );
  }
}
