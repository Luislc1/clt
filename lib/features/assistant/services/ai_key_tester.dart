import 'package:clt/features/assistant/models/ai_config.dart';

abstract interface class AiKeyTester {
  Future<void> testKey(AiConfig config);
}
