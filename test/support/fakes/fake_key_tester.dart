import 'package:clt/features/assistant/models/ai_config.dart';
import 'package:clt/features/assistant/services/ai_exception.dart';
import 'package:clt/features/assistant/services/ai_key_tester.dart';

class FakeKeyTester implements AiKeyTester {
  FakeKeyTester({this.error});

  AiException? error;
  final tested = <AiConfig>[];

  @override
  Future<void> testKey(AiConfig config) async {
    tested.add(config);
    if (error case final error?) throw error;
  }
}
