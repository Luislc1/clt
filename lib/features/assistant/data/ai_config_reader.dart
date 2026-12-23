import 'package:clt/features/assistant/models/ai_config.dart';

abstract interface class AiConfigReader {
  Future<AiConfig?> read();
}
