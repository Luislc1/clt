import 'package:clt/core/storage/key_value_store.dart';
import 'package:clt/features/assistant/data/onboarding_repository.dart';

class KeyValueOnboardingRepository implements OnboardingRepository {
  const KeyValueOnboardingRepository(this._store);

  final KeyValueStore _store;

  static const key = 'onboarding_done';

  @override
  Future<bool> isDone() async => (await _store.read(key)) == '1';

  @override
  Future<void> markDone() => _store.write(key, '1');
}
