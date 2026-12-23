import 'package:clt/core/storage/secure_secret_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SecureSecretStore', () {
    test('grava e lê do armazenamento seguro do aparelho', () async {
      // Arrange
      FlutterSecureStorage.setMockInitialValues({});
      const store = SecureSecretStore();

      // Act
      await store.write('gemini_api_key', 'AIza-1111');

      // Assert
      expect(await store.read('gemini_api_key'), 'AIza-1111');
    });

    test('limpar apaga tudo o que estava guardado', () async {
      // Arrange
      FlutterSecureStorage.setMockInitialValues({'gemini_api_key': 'a', 'openai_api_key': 'b'});
      const store = SecureSecretStore();

      // Act
      await store.clear();

      // Assert
      expect(await store.read('gemini_api_key'), isNull);
      expect(await store.read('openai_api_key'), isNull);
    });
  });
}
