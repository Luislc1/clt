import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/models/ai_provider.dart';
import 'package:clt/features/assistant/models/expense_request.dart';
import 'package:clt/features/assistant/services/ai_client.dart';
import 'package:clt/features/assistant/services/ai_key_tester.dart';
import 'package:clt/features/assistant/services/expense_interpreter.dart';
import 'package:clt/features/entries/models/entry_draft.dart';

class AiService implements ExpenseInterpreter, AiKeyTester {
  AiService(Iterable<AiClient> clients) : _clients = {for (final c in clients) c.provider: c};

  final Map<AiProvider, AiClient> _clients;

  @override
  Future<EntryDraft> parseExpense(AiConfig config, ExpenseRequest request) =>
      _clientFor(config.provider).parseExpense(config, request);

  @override
  Future<void> testKey(AiConfig config) => _clientFor(config.provider).testKey(config);

  AiClient _clientFor(AiProvider provider) =>
      _clients[provider] ?? (throw StateError('Nenhum cliente de IA para ${provider.id}'));
}
